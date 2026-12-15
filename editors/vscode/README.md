# Primer for Visual Studio Code

Colours for `.primer` files, and what `primer language-server` tells the editor about them:

- problems as you write, as `primer check` finds them, warnings too
- go to definition, also into the standard modules written in Primer
- hover: what a name is declared as, with its `uses` line and its comment
- completion after a dot, after `import`, and of the names in reach
- find every use of a name, and rename it everywhere it is used
- the parameters of a function as you write a call to it
- format document, in the layout of `primer format`

## Installing

The extension starts the `primer` command, so Primer has to be installed first. Each release of Primer
has the extension as `primer.vsix`: download it, and

```
code --install-extension primer.vsix
```

or, in VS Code, **Extensions → ⋯ → Install from VSIX…** and choose it.

To build it from the `editors/vscode` folder of the Primer repository instead:

```
npm install
npm run package                                # makes primer.vsix
code --install-extension primer.vsix
```

## Settings

| Setting | |
|---|---|
| `primer.path` | The `primer` command. The default, `primer`, finds it in the `PATH`. Give the whole path if it is somewhere else. Changing it restarts the server. |

**Primer: Restart the language server** in the command palette starts it again, for example after
building a new `primer`.

Files of a `.primer` type are indented with four spaces, as `primer format` lays them out.
