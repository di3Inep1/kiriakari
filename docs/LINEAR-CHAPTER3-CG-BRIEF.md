# 第三章 · 月见神社与葵：剧情 CG 制作提案

状态：四张正式 PNG 已接入第三章剧情。葵的三张单人图以《第一簇火》《石沿下的挂饰》为前章画风参考，按原镜位重修。分层源稿及手机屏幕定位见 [美术制作记录](../art-src/cg/chapter3/README.md)。

## 共通要求

- 正式 CG 1920×1080，16:9，无边框、字幕、水印。建议源稿至少同尺寸，分层源稿存于 art-src/cg/；正式 PNG 存于 godot/content/。
- 角色以 portrait-aoi.png、portrait-aoi-worried.png、portrait-aoi-startled.png 的脸型、眼睛、莓果粉挑染高马尾、黄色大蝴蝶结、耳环为参考，校服自然、干燥、整洁，构图重点为脸、手势与故事物件。
- 色调延续原 CG 的细密手绘纹理、冷暖反差，不转为纯摄影写实；三个核心镜头中发带、手机、挂饰保持一致。
- 现世为干冷荒镇，民居窗户及固定灯笼不发光；暖光来自澪的引灯。第三章重返七月十六日祭后，街灯陆续收起，神社林边已过急雨。
- 陆与葵的恋爱关系没有确立；不表现告白成功、死亡、凶手、巫女姓名或身份实锤。葵单独来到西口靠街的屋檐下，随后在街上和同伴重聚。
- 现有调查图独立使用，不在 CG 内烘焙程序字幕、录制计时、游戏 UI。保留原版 cg-aoi-warning-video.png、cg-rockslide-ribbon.png。

## CG01 · 再回去一次（新增，P1）

正式路径：godot/content/cg-linear-aoi-promise.png

节点：井边见到疑似陆的人以后，葵独自尝试回到十五号。澪在南巷的暗檐下找到葵，蹲下来陪她坐。这时播放低头握挂饰的画面。

镜头：中近景，葵偏画面右侧，单手在胸口下方握住锈蚀小相机。头更低，几束整齐的刘海遮住双眼，保留黄色发带，靠肩颈与姿态表现落寞。澪的提灯由左侧照入，可只见灯和衣袖。下街背景冷暗，保留底部对白安全区。

参考：portrait-aoi-worried.png、investigation/charm-rusted.png、cg-linear-charm.png。不要更改星形镜片、铜相机轮廓、花布带。

原制作提示词：16:9 cinematic hand-painted anime JRPG story illustration, present-day abandoned Japanese mountain town, quiet dry blue-grey night, medium close shot of Aoi with berry-pink highlighted high ponytail, mustard yellow hair bow and small gold hoop earrings, naturally dressed in her dry school uniform, looking down at a tiny aged copper camera charm in her palm, exact star-shaped lens and floral strap from the supplied prop reference, restrained worry and unspoken affection, warm handheld lantern light from a friend just outside frame, dark unlit wooden houses, textured painting, expressive face and hands, no rain, no text, no HUD.

## CG02 · 林间的警告（旧图重制，P0）

正式路径：godot/content/cg-linear-aoi-warning.png

节点：葵已完成拍摄，返回苍真等人身边、共享手机警告之前。旧 CG 中举手机给人看这一动作属于回放，不应放在第一次按下录制前。

镜头：保留 cg-aoi-warning-video.png 的横幅构图和葵的角色表现，调整为面对同伴展示手机。她有急切、紧张但找到线索的神情。背景替换为同一神社右侧林边，参考 investigation/phone-miko-warning.png；无雨、无水洼雨圈，校服干燥整洁。手机屏幕显示同一张巫女抬手警告图；避免假 REC 与播放按钮同时出现。推荐另外交付无 UI 的手机屏幕底层或平面四角定位图供程序合成，若只交整图，画面静帧不得含计时与文字。

原制作提示词：Edit the existing Aoi shrine warning CG, preserve the recognizable heroine, expressive face, yellow hair ribbon, berry-highlighted ponytail, phone-showing gesture and cinematic 16:9 composition. She has just recorded a warning and is showing her own phone to friends. Dry July 15 dusk at the shrine forest edge, match the supplied phone-miko-warning.png shrine environment and the red-white shrine attendant raising an open hand on the phone screen. Remove all falling rain, wet fabric and puddle ripples; natural opaque dry school uniform, age-appropriate framing focused on face and phone, urgent but hopeful expression. No recording timer, text, watermark or conflicting interface. Retain fine painterly texture.

## CG03 · 巷口寻人（新增，P0）

正式路径：godot/content/cg-linear-aoi-last-promise.png

节点：第三章开场。葵在现世井旁说起先前沿路寻陆的情形。灯光里的街口接她急切张望的眼神，随后切回当下，由葵带队寻找陆。

镜头：三分之二侧面中景，取自巷口同伴视角，葵站在画面右侧，视线沿石路望向远处；保留正脸一部分、黄色发带及挂饰识别。手机可自然握在另一手或收起，不必强行全部正面展示。巷道构图严格参照 investigation/ch3-south-open.png 的左侧木屋、右侧石墙、青石地面与消失点。葵仍站在巷外，不跨入危险区。表情有短暂期待而非预知死亡。风动发带，程序可做轻推镜，随后声响切黑；不绘制袭击或塌方瞬间。

原制作提示词：16:9 emotional cinematic anime JRPG CG, Aoi at the outside threshold of the exact open south alley from ch3-south-open.png, dry July 15 blue-hour lighting, matching left wooden eaves, right stone retaining wall and continuous flagstone perspective. Three-quarter side medium shot, recognizable berry-highlighted high ponytail, mustard yellow ribbon, natural dry school uniform, gently clutching the exact corroded copper camera charm with star lens and floral strap, looking down the lane with fragile hope and growing unease, her companion's viewpoint from outside the alley, no stepping into danger, no other person deep in the alley, no collapse, no blood, no culprit, no rain, no text, subtle wind, fine hand-painted texture.

## CG04 · 灯下只剩三人（可选，P2）

正式路径：godot/content/cg-linear-ch3-three-remain.png

节点：现世回归、澪恢复操控、确认葵失踪后，调查遗物或章末前。由群像表达缺席，而非重复遗物特写。

镜头：稍远中景，澪持引灯照向旧落石底部，纱夜与苍真停在安全位置。参考 investigation/ch3-south-blocked.png 和 investigation/ch3-ribbon-phone.png；固定灯笼、窗户熄灭，石缝深处手机黑屏，无人伸手搬石。只画三名角色，留出空位；不画葵或陆的尸体、鬼影或身份暗示。

原制作提示词：16:9 subdued cinematic anime JRPG group scene, three remaining school friends Mio, Saya and Soma outside the old blocked south alley at present-day dry night, Mio holding a small warm guide lantern toward a deep gap under moss-covered boulders, Saya and Soma standing close behind in concern, all matching supplied character portraits, quiet empty space where Aoi should have been, unlit abandoned houses and fixed lanterns, no glowing phone, no rain, no body, no explicit cause of disappearance, painterly fine texture, restrained emotional atmosphere.

## 制作与接入顺序

先做 CG02、CG03 两张核心角色 CG，再做 CG01，CG04 按资源成本选择。CG02 使用旧图编辑或重新构图均可，不要求逐像素复原旧图。

四张同名正式 PNG 已位于 `godot/content/`。接入后需检验剧情触发、跳过、存档恢复、画廊收录是否与原版隔离。六张既有调查图继续负责手机记录、木札、南巷对照、遗物复查。本轮[视觉复核](CHAPTER-1-4-VISUAL-REVIEW.md)确认现世南巷与遗物图的背景固定灯光已经熄灭，不再将其列为未完成项；后续编辑仍须保持此状态。
