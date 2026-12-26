# Publishing

The package is not published. Publishing is a decision of the owner and needs an ohpm account.

1. On [ohpm.openharmony.cn](https://ohpm.openharmony.cn), create the account, add a public key and copy the publish id.
   The key must be RSA in PEM format with a password:
   `ssh-keygen -m PEM -t RSA -b 4096 -f ~/.ssh_ohpm/appdimens`.
2. Check that the name `appdimens` is free. A name with a scope, such as `@group/appdimens`, needs an organization there.
   Changing the name means changing `library/oh-package.json5`, the example and the imports in the docs.
3. Set the version in `library/oh-package.json5` and write it in `library/CHANGELOG.md`.
4. Build: `hvigorw assembleHar --mode module -p module=library@default -p product=default -p buildMode=release`.
5. Run the example app from that file on a device and go through the list in [Testing](TESTING.md#not-tested-yet).
6. Publish:

   ```bash
   ohpm config set key_path ~/.ssh_ohpm/appdimens
   ohpm config set publish_id <publish id>
   ohpm publish library/build/default/outputs/default/library.har
   ```

7. Create the tag `v<version>` and a GitHub release, and change the section Install of the README.

ohpm reviews each package before it appears.
