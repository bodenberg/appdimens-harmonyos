# Security

Report a vulnerability in private, with
[GitHub security advisories](https://github.com/bodenberg/appdimens-harmonyos/security/advisories/new). Please do not open a
public issue.

What the library promises:

- Formulas and JSON documents are data. They are parsed, never run as code, and always finish.
- Text with more than 200 levels of nesting is refused, so it cannot exhaust the stack.
- A document with an error registers nothing.
- The library asks for no permission, uses no network and stores nothing.
