# Publishing

The package is not published. Publishing is a decision of the owner and needs an ohpm account.

1. On [ohpm.openharmony.cn](https://ohpm.openharmony.cn), create the account. A login with GitCode works. A guide says that
   the site also asks to verify the identity, and we do not know what it accepts from people outside China: check this first.
   - Create the key. It must be RSA in PEM format, and the site refuses a key without a password:
     `ssh-keygen -m PEM -t RSA -b 4096 -f ~/.ssh_ohpm/appdimens`.
   - In 个人中心 (personal center) › 认证管理 (authentication management), press 新增 (add) and paste `appdimens.pub`, the
     public half.
   - In 个人中心, press 复制发布码 (copy publish_id).
2. Check that the name `appdimens` is free. A name with a scope, such as `@group/appdimens`, needs an organization there.
   Changing the name means changing `library/oh-package.json5`, the example and the imports in the docs.
3. Set the version in `library/oh-package.json5` and write it in `library/CHANGELOG.md`.
   Remove "It is not there yet" from `library/README.md`.
4. Build: `hvigorw assembleHar --mode module -p module=library@default -p product=default -p buildMode=release`.
5. Run the example app from that file on a device and go through the list in [Testing](TESTING.md#not-tested-yet).
6. Publish:

   ```bash
   ohpm config set key_path ~/.ssh_ohpm/appdimens
   ohpm config set publish_id <publish id>
   ohpm config set publish_registry https://ohpm.openharmony.cn/ohpm
   ohpm publish library/build/default/outputs/default/library.har
   ```

7. Create the tag `v<version>` and a GitHub release, and change the section Install of the README.

`ohpm publish` asks for the password of the key. ohpm reviews each package before it appears, and the answer comes in 个人中心 ›
消息 (messages). The readme of the package must show `ohpm install appdimens`, or the review refuses it. A version that was
approved can never be used again.

## The key

Publish the first version from your own computer: the private key and its password never leave it, and no secret is needed on
GitHub. This repository has no workflow that publishes, because CI does not build the `.har` yet. If one is added, the private
key, its password and the publish id go only into the
[secrets of this repository](https://github.com/bodenberg/appdimens-harmonyos/settings/secrets/actions), never into a file.

These steps come from published guides. They were not tried here.
