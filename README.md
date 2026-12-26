# bidama-tsukiawase

tsukiawase (突き合わせ): a spec held against its code — parts, layers, promises, debts and claims, each difference one sentence

tsukiawase (突き合わせ): a blue bidama: a spec held against its code — parts, layers, promises, what is owed and what is claimed, each difference one sentence

## Use

In a project's Bluefile:

```
source("bidama-tsukiawase", "github:pleme-io/bidama-tsukiawase", "bidamas")
```

Then run `blue lock .` and load it from a `.b` file:

```
use("tsukiawase", ...)
```

## Develop

```
nix flake check
BLUE_PATH=bidamas blue test bidamas/tsukiawase/tsukiawase.b
```

`nix flake update blue` takes a new blue.

## Regenerate

The locks and the catalogue are generated, never edited:

```
blue lock . bidamas/*/ spec/shiyou
nix flake lock
nix run .#regen
```

`bidamas/`, `heni/`, `spec/`, `gen/test-beside.baseline`, `Bluefile.lock` and `flake.lock` belong to this repository; every other file is rendered by repo-forge from this repository's `(defrepo bidama-tsukiawase ...)` row in pleme-io/repo-forge `repos.lisp`; `repo-forge check --catalog repos.lisp --only bidama-tsukiawase` says where it drifted.

## History

Split from pleme-io/blue's `bidamas/tsukiawase` with its history.
