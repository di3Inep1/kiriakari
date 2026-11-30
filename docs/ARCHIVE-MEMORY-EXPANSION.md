# 回忆 CG 与书库章节扩充

日期：2026-11-17。

## 体验与故事

千纸鹤补写姐妹一起折歪纸鹤的日常，让「姐姐也有自己的明天」成为书库录音的伏笔。神社解谜后可再问栞当年的愿望，她会把线索指向书库。新增三张可回看的剧情 CG：纸鹤的愿望、归舟之歌、没说完的春天；总计五张。每张按相应回忆或章节进度解锁，兼容旧存档，合照不会误解锁其他 CG。首次触发只播放一次，手记可重看。

三张新 CG 已按反馈重新调整神情与姿势：纸鹤是轻快嬉笑，神社是专注护火，录音是强撑镇定但含泪害怕。保持人物、服装、红丝带与画风一致，不沿用同一种温柔微笑。

书库由26×22收紧为20×18格，划分北侧书架与记录柜、东西登记桌、西侧档案抽屉、南侧阅览与录音区。统一重绘书架、闭/开记录柜、阅览桌、录音桌、文件桌、卡片柜与索引板。撤掉地面野草，保留窗、油灯、时钟与盆栽。

原方形凳子的俯视角与书桌不一致，已另画配套阅览椅：显示坐面、前沿、靠背与椅腿，采用同一斜俯视角与木材细节，统一落地位置。四把椅子朝向对应书桌，维持1×1格碰撞，站房原素材不受影响。

## 书库流程

1. 首次进入书库有一次性叙事，可调查北墙索引寻找位置。
2. 寄信登记与旧闸报告在现世可读；借灯簿需要引灯恢复墨迹。三份材料各说明一段先后关系，记入线索手记，章节目标显示0–3份的进度。
3. 值日手记说明记录柜用法，排序面板显示已读材料。未收齐仍可依推断直接尝试；错误答案不消耗道具或进度。
4. 正确顺序仍为寄信、借灯、开闸、敲钟。解开后柜门真实切换到打开素材，机关按钮替换为回忆中的「最后一页」，钟楼开放。
5. 新玩家解谜前听录音只有雨声；解开后能读便笺、听完整告白并播放录音CG。旧存档已取得录音的玩家仍可正常重听，不失去既有回忆。

保留原有四段核心回忆和四种结局条件，新增调查与CG补充情感，不增加结局收集门槛。改布局时旧位置自动落在安全地面，已完成剧情、材料与回忆保留。

## 素材保存与接入

所有新原图使用内置image_gen制作。项目保存：

- assets/cg-crane-wish.png
- assets/cg-shrine-promise.png
- assets/cg-archive-confession.png
- assets/archive-furnishings.png
- assets/archive-reading-chairs.png

家具和椅子统一导入assets/interior-native-32.png、assets/interior-native-48.png，按原生像素显示，保持生成原图比例。书库图集按实际图像1774×887的槽位记录裁切，未按错误的等分行高切割。开/关柜门共用裁切范围，避免切换时跳动。

## 验证

44项规则检查通过：新增书库线索持久化、章节目标和整张室内地面连通性，逐一检查所有调查物与出口的可达性。

完整浏览器通关覆盖新纸鹤CG、神社CG、三份记录、谜题错误恢复、柜门打开、最后一页、录音CG、全章节与四种结局，错误为0。--archive-chapter专项覆盖现世/回忆墨迹、解谜前录音、画廊未发现内容锁定、旧进度解锁、重复收听不重复首次播放、刷新续玩、390px原生家具与CG回看。最终配套椅子仍采用相同碰撞，专项再次通过。构建检查通过。

预览：preview-archive-overview.png、preview-archive-refined-mobile.png、preview-cg-crane.png、preview-cg-shrine.png、preview-cg-confession.png、preview-cg-confession-mobile.png。

## 初始生成提示词

### 纸鹤 CG
```text
Use case: illustration-story. New original landscape16:9 story CG for Japanese mystery RPG Kiriakari. Reference image supplies the TWO sisters' faces, hairstyles, clothing and painterly anime style only. Younger sister with short dark bob and cream floral yukata, older sister with long dark hair tied with a small red ribbon and pale yukata with subdued red sash. Both fully clothed. A tender memory beneath a weathered wooden house eave at blue-hour summer evening: older sister patiently teaches the younger to fold ONE tiny red paper crane on a low wooden verandah, younger holds a slightly crooked white crane. A finished red crane hangs from a thin thread under the eave, tied with a red cord, a few unfolded squares nearby. Warm lantern light on their hands, deep cool street foliage and hydrangeas behind. Quiet bittersweet affection, gentle cinematic composition, restrained textured brushwork and subtle film grain, natural hands and proportions, warm amber/cool indigo palette matching reference. Focus on the sisters' shared action and the small meaningful crane, not a room full of a thousand birds. No text, captions, UI, split panels, logos, frame, or watermark. Full-bleed game CG.
```

### 神社 CG
```text
Use case: illustration-story. New original landscape16:9 cinematic memory CG for Japanese mystery RPG Kiriakari. Reference supplies two sisters' character identities and textured painterly anime style: younger short dark bob, cream floral yukata; older long dark hair and red ribbon, pale yukata and muted red sash. Both fully clothed. At a small rural Shinto shrine on a summer festival night, they kneel beside a low grey stone plinth bearing FOUR small paper votive lanterns. Older sister points gently to their four emblems: crescent moon, mountain, river waves, small boat, shown as pictures rather than written words. Younger carefully cups her hands to protect a tiny flame. Wooden haiden with a complete curved tiled roof, straw shimenawa and white shide softly visible behind; a vermilion torii and mossy stone lantern far to the side, not cluttered. Quiet shared ritual and promise of coming home, warm amber light on faces and fingertips, blue-green garden shadows, fine organic painted texture, poignant but hopeful. Match reference character design, no extra people. No text, symbols floating in the air, UI, captions, borders, collage or watermark.
```

### 录音 CG
```text
Use case: illustration-story. New original landscape16:9 story CG for Japanese mystery RPG Kiriakari. Reference image supplies the OLDER sister's character identity and painterly anime style: long dark hair loosely tied with red ribbon, pale modest yukata with muted red sash, fully clothed. She sits ALONE at an old school library wooden reading desk on the night of a flood warning, quietly recording a message into a small vintage portable cassette recorder. Her hand rests near its record button, she holds back tears and tries to smile, exhaustion and fear human and restrained rather than melodrama. A warm small wood-framed hand lantern on desk, an unfinished handwritten letter whose words are unreadable, worn books and shelves, rain streaks on the dark window, vague flooded street reflections outside. Her gaze slightly lowered toward the recorder. Camera intimate medium-wide three-quarter view with environment breathing room, warm amber against cool indigo, expressive subtle face, painterly textured shading and fine film grain matching reference. No other characters, no ghost double, no subtitles, no readable text, UI, borders, collage or watermark. Do not show graphic injury or death.
```

### 书库家具
```text
Use case: stylized-concept. Transparent production sprite atlas for a classic top-down 2D Japanese mystery RPG old school library. EXACT4 columns by2 rows, EIGHT equal square slots. Orthographic south-facing RPG furniture, top surfaces slightly visible, parallel axes, NOT isometric. Crisp detailed pixel clusters, subtle antique warm dark wood, brass hardware, muted cream paper, overhead-left light. Each object isolated on genuinely transparent background with equal generous padding, NO baked floor or room. Designed for48px tiles, protagonist40px tall. Row1: (0) old tall bookcase2tiles wide and3tiles visualheight, narrow rows of small worn books and label cards with unreadable marks; (1) locked archive cabinet2tiles wide and2tiles high, twin wooden drawers and glass doors, slim bronze latch; (2) EXACT same cabinet and same silhouette/registration but latch open, doors slightly parted WITHIN same footprint, a small paper envelope now visible inside; (3) low reading desk2tiles wide1tile high with one small exercise notebook and pencil, books only quarter of tabletop width. Row2: (4) same low desk size2x1 with small vintage cassette recorder and one cassette, recorder less than one third desk width; (5) small document sorting desk2x1 with tied folders and ONE tiny unopened envelope, human scale; (6) narrow library card catalogue1tile wide2tiles high, several small drawers and tiny brass knobs; (7) wall-mounted school bulletin board2tiles wide1tile high with pinned papers and a simple route diagram, no readable lettering. All eight separate, no overlap, no characters, no chairs, no captions, no perspective foreshortening, no shadows outside silhouette.
```

### 配套座椅
```text
Use case: stylized-concept. Production game sprite atlas, genuinely transparent background, EXACTLY TWO equal square cells horizontally. Input image is STYLE AND MATERIAL REFERENCE: copy the warm antique walnut color, fine restrained grain, edge highlights, joinery and crisp pixel-art density of its library reading desks. Draw two views of ONE matching simple wooden school-library reading chair, compact rectangular dark walnut seat, thin squared legs, modest low wooden slat back, no upholstery, no metal office parts. LEFT cell: chair facing NORTH, back toward viewer, to be placed immediately south of a reading desk and used by a character looking up at the desk; show the back of the low slat backrest and a small portion of seat beyond it. RIGHT cell: same chair facing SOUTH, front toward viewer, show seat and slat backrest behind. Orthographic classic top-down RPG perspective with top surfaces slightly visible, not isometric, parallel axes. Same silhouette scale and ground baseline in both views, each footprint ONE tile, visible heightONE tile at48px desktop or32px mobile; character40px high. Seat should be modestly narrower than one tile, with simple square joints, no oversized chair. Low contrast antique dark brown highlights matching the reference furniture, consistent upper-left light and fine pixel outlines. Equal transparent padding. No floor, no baked background, no labels, no people, no props. Purpose: replace mismatched square stools with reading chairs that visibly belong to the new library tables.
```

## 表情修订要求

纸鹤：保持姐妹身份、衣装、屋檐与纸鹤，姐姐有自然的小笑声、张开一点的嘴、带笑眯起的眼睛和向妹妹轻倾的头，妹妹一起笑；不能只是忧伤微笑。

神社：保留同一场景和灯阵，姐姐闭嘴专注、眉头稍收、眼神落在火苗上，一只手靠近妹妹的手帮忙挡风；妹妹认真看火，不摆拍微笑。

录音：移除原有托腮微笑，姐姐眼眶湿润、内眉轻抬、嘴唇微张，一只手捏住胸前衣袖，另一只手犹豫地放在录音键旁，肩膀稍紧；克制地表现害怕和不舍，不夸张哭喊。

