# Contributing

| Folder | Content |
|---|---|
| `library` | The package. `core` is the math, `custom` the custom strategies, `ui` the parts that talk to the system |
| `library/src/main/ets/strategies` | The short names. Generated: change `tools/generate-names.mjs` and run `npm run generate` |
| `example` | The example app |
| `conformance` | The adapter for the conformance kit of the family |

Before a pull request, run the commands in [Testing](docs/TESTING.md#run-the-checks). Open the repository in DevEco Studio to
build and run the example.

The math follows the [specification](https://github.com/bodenberg/appdimens/blob/main/conformance/SPEC.md). Propose a change
to it in the hub first.
