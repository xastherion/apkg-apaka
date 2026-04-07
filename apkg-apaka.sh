#!/bin/bash
# autopkg wrapper: search a munki recipe, add/update its repo, create an override, run it, and optionally add it to a recipe list.

# --- Configuration ---
REPO_BASE_PATH="$HOME/Library/AutoPkg/RecipeRepos"
RECIPE_LIST_DIR="$HOME/Library/AutoPkg/RecipeList"

[ -z "$1" ] && { echo "Usage: $0 <app_name>" >&2; exit 1; }
APP_NAME="$1"

# --- 1. Search for a munki recipe ---
RECIPE_LINE=$(autopkg search "$APP_NAME" | grep -i munki | head -n 1)
[ -z "$RECIPE_LINE" ] && { echo "Error: No '.munki' recipe found for '$APP_NAME'." >&2; exit 1; }

# Normalize whitespace to tabs and extract recipe name + repo (columns 1 and 2)
RECIPE_NAME_FULL=$(echo "$RECIPE_LINE" | tr -s '[:space:]' '\t' | cut -f 1)
REPO_FULL_NAME=$(echo  "$RECIPE_LINE" | tr -s '[:space:]' '\t' | cut -f 2)
[ -z "$REPO_FULL_NAME" ] && { echo "Error: Could not extract repository name." >&2; exit 1; }

# Derive names from full recipe name and repo:
#   'CotEditor.munki.recipe.yaml' -> RECIPE_SHORT_NAME='CotEditor.munki' -> APP_BASE_NAME='CotEditor'
#   'jessepeterson-recipes'       -> REPO_NAME='jessepeterson'
RECIPE_SHORT_NAME=$(echo "$RECIPE_NAME_FULL" | sed 's/\.recipe\.yaml$//; s/\.recipe$//')
APP_BASE_NAME=$(echo "$RECIPE_SHORT_NAME" | sed 's/\.munki$//')

echo "INFO: Recipe: $RECIPE_NAME_FULL  |  Repo: $REPO_FULL_NAME"

# --- 2. Add or update the recipe repository ---
REPO_URL="https://github.com/autopkg/$REPO_FULL_NAME"
REPO_DIR="$REPO_BASE_PATH/$REPO_FULL_NAME"

if [ -d "$REPO_DIR" ]; then
    echo "INFO: Updating repository '$REPO_FULL_NAME'..."
    autopkg repo-update "$REPO_URL" || { echo "Error: Repository update failed." >&2; exit 1; }
else
    echo "INFO: Adding repository '$REPO_FULL_NAME'..."
    autopkg repo-add "$REPO_URL" || { echo "Error: Repository addition failed." >&2; exit 1; }
fi

# --- 3. Create override and update trust-info ---
OVERRIDE_NAME="local.munki.$APP_BASE_NAME"
OVERRIDE_FILE="$HOME/Library/AutoPkg/RecipeOverrides/$RECIPE_SHORT_NAME.recipe"

autopkg make-override --force "$RECIPE_SHORT_NAME" || { echo "Error: Override creation failed." >&2; exit 1; }
autopkg update-trust-info "$OVERRIDE_NAME"         || { echo "Error: Trust-info update failed." >&2; exit 1; }

echo ""
echo "INFO: Override ready: $OVERRIDE_NAME  ($OVERRIDE_FILE)"
echo ""

# --- 4. Optionally edit the override ---
read -p "Edit override now? (Y/n): " ans; ans=${ans:-Y}
if [[ "$ans" =~ ^[Yy]$ ]]; then
    [ ! -f "$OVERRIDE_FILE" ] && { echo "Error: Override file not found: $OVERRIDE_FILE" >&2; exit 1; }
    ${EDITOR:-vim} "$OVERRIDE_FILE"
fi

# --- 5. Run the recipe ---
echo ""
read -p "Run recipe now? (Y/n): " ans; ans=${ans:-Y}
if [[ ! "$ans" =~ ^[Yy]$ ]]; then
    echo "INFO: Run manually with: autopkg run $OVERRIDE_NAME"
    exit 0
fi

autopkg run "$OVERRIDE_NAME" || { echo "Error: Recipe execution failed." >&2; exit 1; }
echo ""

# --- 6. Optionally add override to a recipe list ---
read -p "Add to an execution list? (Y/n): " ans; ans=${ans:-Y}
[[ ! "$ans" =~ ^[Yy]$ ]] && exit 0

[ ! -d "$RECIPE_LIST_DIR" ] && { echo "Error: Directory '$RECIPE_LIST_DIR' does not exist." >&2; exit 1; }

# Collect list_*.txt files
lists=()
while IFS= read -r f; do lists+=("$(basename "$f")"); done \
    < <(find "$RECIPE_LIST_DIR" -maxdepth 1 -name "list_*.txt" -type f | sort)

[ ${#lists[@]} -eq 0 ] && { echo "Error: No list_*.txt files in '$RECIPE_LIST_DIR'." >&2; exit 1; }

echo "Available lists:"
for i in "${!lists[@]}"; do echo "  $((i+1)). ${lists[$i]}"; done
echo ""
read -p "Select list (1-${#lists[@]}): " sel

if [[ "$sel" =~ ^[0-9]+$ ]] && (( sel >= 1 && sel <= ${#lists[@]} )); then
    list_file="$RECIPE_LIST_DIR/${lists[$((sel-1))]}"

    if grep -q "^$OVERRIDE_NAME$" "$list_file"; then
        echo "INFO: Override already in '${lists[$((sel-1))]}'."
    else
        echo "$OVERRIDE_NAME" >> "$list_file"
        echo "SUCCESS: '$OVERRIDE_NAME' added to '${lists[$((sel-1))]}'."
        # Ensure MakeCatalogs.munki is always last
        if grep -q "^MakeCatalogs\.munki$" "$list_file"; then
            { grep -v "^MakeCatalogs\.munki$" "$list_file"; echo "MakeCatalogs.munki"; } > "$list_file.tmp"
            mv "$list_file.tmp" "$list_file"
        fi
    fi
else
    echo "Error: Invalid selection." >&2
fi
