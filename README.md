# apkg-apaka
paketer for the paketer autopkg

# apkg-apaka

A lightweight bash wrapper for [AutoPkg](https://github.com/autopkg/autopkg) that streamlines the workflow of searching, configuring, and executing munki recipes with optional batch management.

## Features

- **Recipe Search**: Automatically finds munki recipes for any application
- **Repository Management**: Adds or updates the recipe repository locally
- **Override Creation**: Generates and trusts the recipe override
- **Interactive Editing**: Optional override customization before execution
- **Recipe Execution**: Runs the override with a single command
- **Batch List Management**: Optionally adds executed recipes to curated execution lists
- **MakeCatalogs Ordering**: Ensures `MakeCatalogs.munki` always runs last in any list

## Requirements

- macOS 10.10+
- [AutoPkg](https://github.com/autopkg/autopkg) installed and configured
- Bash 4.0+

## Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/apkg-apaka.git
   cd apkg-apaka
   ```

2. Make the script executable:
   ```bash
   chmod +x apkg-apaka.sh
   ```

3. (Optional) Add to your PATH for global access:
   ```bash
   sudo ln -s $(pwd)/apkg-apaka.sh /usr/local/bin/apkg-apaka
   ```

## Usage

```bash
./apkg-apaka.sh <app_name>
```

### Example

```bash
./apkg-apaka.sh Firefox
```

## Workflow

1. **Search**: Script searches AutoPkg's recipe database for a munki recipe matching the app name
2. **Repository**: Adds or updates the recipe's source repository
3. **Override**: Creates a local override and updates trust information
4. **Edit** (optional): Opens the override in your default editor for customization
5. **Execute**: Runs the recipe
6. **List Management** (optional): Adds the override to one of your batch execution lists
7. **Ordering**: Automatically ensures `MakeCatalogs.munki` is the last recipe in the list

## Directory Structure

The script expects the following directories:

```
~/Library/AutoPkg/
├── RecipeRepos/          # Recipe repositories (managed by AutoPkg)
├── RecipeOverrides/      # Override files (managed by AutoPkg)
└── RecipeList/
    ├── list_prod.txt     # Production recipes
    ├── list_test.txt     # Test recipes
    ├── list_all.txt      # All recipes
    └── list_error.txt    # Error handling recipes
```

Each `.txt` file in `RecipeList/` should contain one recipe name per line:

```
local.munki.Firefox
local.munki.Chrome
local.munki.VLC
MakeCatalogs.munki
```

## Prompts

The script will ask:

1. **Edit override now?** — Customize the recipe before execution (default: Yes)
2. **Run recipe now?** — Execute the recipe (default: Yes)
3. **Add to an execution list?** — Add to batch management (default: Yes)
4. **Select list** — Choose which list to add the recipe to

All prompts default to `Yes` if you just press Enter.

## Output

The script provides clear feedback at each step:

```
INFO: Recipe: CotEditor.munki.recipe.yaml  |  Repo: autopkg-recipes
INFO: Updating repository 'autopkg-recipes'...
INFO: Override ready: local.munki.CotEditor  (/Users/admin/Library/AutoPkg/RecipeOverrides/...)

Edit override now? (Y/n): n
Run recipe now? (Y/n): y
...
Add to an execution list? (Y/n): y
Available lists:
  1. list_prod.txt
  2. list_test.txt
Select list (1-2): 1
SUCCESS: 'local.munki.CotEditor' added to 'list_prod.txt'.
```

## Error Handling

- Missing arguments: Shows usage
- Recipe not found: Exits with error
- Repository operations fail: Exits with error
- Recipe execution fails: Exits with error
- Invalid list selection: Shows error and exits gracefully

## Tips

- **Batch Execution**: Use your lists with other tools to run multiple recipes:
  ```bash
  while read recipe; do autopkg run "$recipe"; done < ~/Library/AutoPkg/RecipeList/list_prod.txt
  ```

- **Override Customization**: Edit prompts allow you to modify variable overrides, paths, or other recipe parameters before running

- **Editor**: Set your preferred editor with the `EDITOR` environment variable:
  ```bash
  export EDITOR=nano
  ./apkg-apaka.sh Firefox
  ```

## License

MIT

## Contributing

Contributions are welcome! Feel free to open issues or submit pull requests.

## Support

For issues with AutoPkg itself, visit the [AutoPkg GitHub repository](https://github.com/autopkg/autopkg).
