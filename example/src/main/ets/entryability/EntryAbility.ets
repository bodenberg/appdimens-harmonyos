import { UIAbility } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { attachWindow, loadStrategies, WindowBinding } from 'appdimens';

export default class EntryAbility extends UIAbility {
  private dimens?: WindowBinding;

  onCreate(): void {
    const file = this.context.resourceManager.getRawFileContentSync('strategies.json');
    try {
      loadStrategies(util.TextDecoder.create('utf-8').decodeToString(file));
    } catch (error) {
      // The message says which field is wrong. The app goes on with the strategies it already has.
      hilog.error(0x0000, 'AppDimens', 'strategies.json: %{public}s', (error as Error).message);
    }
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    // From here on, every size follows the window.
    this.dimens = attachWindow(stage.getMainWindowSync());
    stage.loadContent('pages/Index', () => this.dimens?.refresh());
  }

  onWindowStageDestroy(): void {
    this.dimens?.detach();
  }
}
