# Packages: an example

Two packages, the shelf they are published on, and a program that uses them.

| Folder | |
|---|---|
| `shades/` | A package with one module, `mix`. It needs nothing. |
| `colors/` | A package with two modules, `palette` and `names`. It needs `shades`, which `primer get` put in `colors/packages`. |
| `shelf/` | The shelf: for each package an `index.json` and an archive of each version. `primer publish` wrote it. |
| `paint/` | A program that says `import colors.palette`. `primer add colors` wrote its `primer.toml` and `primer.lock`, and put both packages in `paint/packages`. |

Run the program:

```
cd examples/packages/paint
primer run main.primer
```

Do it all again from nothing:

```
cd examples/packages
rm -r shelf paint/packages paint/primer.lock colors/packages colors/primer.lock

cd shades && primer publish             # to ../shelf, which its primer.toml names
cd ../colors && primer get && primer publish
cd ../paint && primer get               # shows what each package can use, and asks
primer run main.primer
```

The archives come out with the same hashes as before, since an archive is the same bytes whoever
packs it and whenever: `paint/primer.lock` is the same file afterwards.

`colors` can use `files under palettes/`, because its function `keep` writes there, and `primer add`
says so before the package is taken. The program does not call `keep`, so
`primer check --effects main.primer` says only `console`.
