# appdimens

Responsive dimensions for ArkTS and ArkUI: write `16` once and get the right size on phones, foldables, tablets, computers,
watches and TVs.

```ts
import { sdp, ssp } from 'appdimens';

Column() {
  Text('Hello').fontSize(ssp(16))
}
.padding(sdp(16))
```

Install it from ohpm. It is not there yet: until then, follow the guide linked below.

```bash
ohpm install appdimens
```

Attach the main window once, in `onWindowStageCreate` of your `UIAbility`:

```ts
this.dimens = attachWindow(stage.getMainWindowSync());
stage.loadContent('pages/Index', () => this.dimens?.refresh());
```

Needs API 12 or later. Guide, API, custom strategies and example app:
[github.com/bodenberg/appdimens-harmonyos](https://github.com/bodenberg/appdimens-harmonyos). Apache 2.0.
