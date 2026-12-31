# Spirit Beast Realm

Toàn bộ chữ trong game là tiếng Anh; tài liệu này và chú thích trong code là tiếng Việt.

> **[Unverified]** Game chưa được chạy trong Roblox Studio. Logic đã được test bằng bộ mô phỏng engine tự viết; ảnh trong `preview/` là ảnh dựng lại từ dữ liệu game, không phải ảnh chụp trong Roblox. Hãy bấm Play thử theo mục 1 trước khi phát hành.

## Nhật ký cập nhật

Bản mới nhất ở trên cùng. Chơi tại: https://www.roblox.com/games/131162456596098

### Bản 19 (01/01/2027)
- Đổi nhân vật thì bỏ hết nhiệm vụ đang nhận (QUEST và HUNT), tiến độ dở mất; nhân vật mới nhận lại ở NPC. Ba nhiệm vụ hướng dẫn đầu game giữ nguyên.
- AUTO: nhân vật chưa đủ cấp của đảo thì không farm ở đảo đó nữa, tự về đảo hợp cấp.
- AUTO chỉ nhận nhiệm vụ boss ở đúng đảo đang đứng, khi boss có mặt và cấp của mình từ cấp boss tới hơn boss 5 cấp; đã qua đảo khác hoặc vượt cấp thì không nhận nữa, đang giữ thì bỏ. Boss của đảo đang có mặt thì AUTO nán lại tới khi đủ cấp đánh nó rồi mới sang đảo mới.

### Bản 18 (01/01/2027)
- Màn dịch chuyển và màn đổi nhân vật phủ kín cả màn hình (trước đây chỉ là một vòng tròn ở giữa).
- AUTO được dịch chuyển khi sang đảo khác đã mở cổng; đảo chưa mở cổng, hoặc đi lại trong cùng một đảo, thì vẫn đi bộ hoặc cưỡi thú.
- Lệnh admin: chỉ tài khoản được chỉ định mới dùng được; tài khoản khác gõ lệnh thì game báo tên đăng nhập đó không có quyền.

### Bản 17 (31/12/2026)
- AUTO không tự dịch chuyển nữa: sang đảo mới hay bị kẹt đều đi bộ hoặc cưỡi thú.
- AUTO nhìn trước mặt để nhảy qua bậc thấp, nhảy hai lần qua tường vừa, vòng qua tường và cây; vào góc kín thì tự dò đường ra; hồ chắn đường thì đi vòng; rơi xuống hồ thì bơi vào bờ và bật lên.
- Bảng Portals mới: 13 nơi hiện cùng lúc ở bên trái, bên phải là cổng, cấp, quái, boss, quặng của nơi đang chọn và một nút lớn.
- Màn dịch chuyển mới: đường hầm ánh sáng theo màu của đảo, huy hiệu, tên, cấp, thanh đường đi.
- Hình nhân vật trên bản đồ nhỏ thu nhỏ lại.
- Nhiệm vụ đánh boss: nhận ở NPC của từng đảo khi đủ cấp của boss, làm lại được, thưởng nhiều hơn nhiệm vụ săn.
- Hướng dẫn chỉ còn 3 bước lúc mới chơi, có nút Skip. Các nhiệm vụ ở đảo chỉ còn đánh quái và boss (bỏ mở 15 trứng, ghép pet, lên cấp 70).
- AUTO: boss đang có mặt và đủ cấp thì nhận nhiệm vụ boss, không thì nhận nhiệm vụ săn quái hợp cấp; gục hai lần vì boss thì nghỉ con đó 15 phút.
- Ngắm chiêu bằng chuột: lấy đúng chỗ con trỏ trên mặt đất ngang chân, trỏ vào quái thì lấy quái đó; cây, nhà nằm trước máy quay không làm lệch hướng nữa. Nhân vật giữ mặt theo hướng ngắm, đòn thường không tự xoay về quái gần nhất.
- Đòn vòng đỏ của mọi boss, quái, Raid, Dungeon: chấm trúng theo lúc người chơi thấy đòn nổ (bù độ trễ mạng tới 0,35 giây). Trúng đòn thì hiện số máu mất, chớp đỏ, rung.
- Lệnh admin trong khung chat, chỉ tài khoản được chỉ định dùng được: /gem /gold /xp /level /buff /heal /item /event, gõ /admin để xem danh sách.

### Bản 16 (31/12/2026)
- Bốn vùng mới nối tiếp Crystal Abyss: Haunted Swamp (cấp 155–200), Sakura Empire (200–240), Thunder Highlands (240–285), Sky Sanctuary (285–330). Cấp tối đa tăng từ 200 lên 330.
- Mỗi vùng mới có 4 loại quái, 1 boss với 4 chiêu, khu chợ, trứng, vũ khí, bộ trang bị, quặng, cá, thời tiết riêng; thêm 15 nhiệm vụ cốt truyện.
- Đất hoang có bầy quái 3–5 con, mỗi vùng một mini-boss (8 phút hồi một lần), 5 làng, 5 trạm nghỉ, 5 tháp canh, 14 phế tích có rương.
- Boss Rush có 10 boss.
- Sửa: cú bổ nhào của Demon Dragon và vệt lửa không còn trúng cùng một lúc; dời hầm mỏ ra xa dãy phòng Dungeon, Raid.

### Bản 15 (31/12/2026)
- Bỏ biển: cả thế giới là một khối đất liền, vùng nào cũng đi bộ tới được; biển thay bằng hồ, đồi, đất hoang, có núi viền ngoài cùng.
- Bản đồ rộng hơn: mỗi chiều gấp khoảng 1,33 lần bản 14.
- Thuyền đổi thành thú cưỡi. Ai đã mua thuyền thì có con thú tương ứng. Nút RIDE hoặc phím B.
- AUTO tự khai thác: chặt cây, đào mỏ, câu cá; bật trong bảng Gathering.

### Bản 14 (31/12/2026)
- Ra khỏi Dungeon, Raid, Tower thì về đúng chỗ đã vào.
- Quái và boss nhiều máu, đánh đau hơn; quái thường có chiêu riêng.
- AUTO chỉ đánh quái của nhiệm vụ, tự thoát chỗ kẹt, tự đóng bảng cổng, tự đi thuyền sang đảo mới khi đủ cấp.
- Giảm vàng từ quái và nhiệm vụ.
- Thêm nút Abandon để huỷ nhiệm vụ nhận từ NPC; nhiệm vụ hướng dẫn còn 3.
- Thông báo khi đủ cấp sang đảo mới.
- Thợ đóng thuyền ở 9 bến: mua và đóng thuyền tại đó, bỏ nút gọi thuyền và mục thuyền trong cửa hàng.
- Rương có thêm quặng, một ít tiền và kim cương; ít kinh nghiệm hơn.
- Màn hình tải sáng, nổi hơn.
- Cây, đá, trứng, cổng, bọt nước thành hình tròn; nhân vật và quái được vát cạnh. Còn lại: mặt đất vẫn là các bậc phẳng.

### Bản 13 (30/12/2026)
- Màn hình tải mới, hiệu ứng lên cấp mới.
- Người câu cá ngồi ở 9 bến; nút câu chỉ hiện khi sát nước.
- Boss không hồi đầy máu ngay khi người chơi gục.
- Bản đồ nhỏ hiện mặt nhân vật đang dùng; chỉ đường bám đúng NPC đã chọn.
- NPC nhiệm vụ nổi bật hơn; AUTO tự đi nhận nhiệm vụ, không tự uống thuốc.

### Bản 12 (30/12/2026)
- 14 nhân vật có chiêu khác nhau, phim ra mắt cho 5 nhân vật hiếm nhất.
- Boss có thêm chiêu và màn ra mắt; rương xuất hiện ngẫu nhiên.
- Chặt cây, đào mỏ, câu cá; nâng cấp đồ cần nhiều loại nguyên liệu.

### Bản 8–11 (30/12/2026)
- Thế giới rộng hơn, khu chợ thoáng hơn, hồi sinh ở đảo vừa chết.
- Vẽ lại nhân vật, quái, vũ khí, trứng, bản đồ.
- Quặng riêng từng đảo, chế vũ khí và giáp.
- Mỗi nhân vật có cấp riêng.

## 1. Mở và chạy thử

1. Có hai bản cùng nội dung, chỉ khác giao diện: `build/SpiritBeastRealm.rbxl` (giao diện thường) và `build/SpiritBeastRealm-pixel.rbxl` (giao diện pixel). Mở một bản bằng Roblox Studio, bấm **Play** (F5). Bản đồ được dựng lúc server khởi động nên trước khi bấm Play chỉ thấy khoảng trống.
2. Thử nhiều người: tab **Test** → chọn 2 players → **Start**.
3. Lưu dữ liệu: đăng game lên trước, rồi vào **File ⟩ Experience Settings ⟩ Security ⟩ Enable Studio Access to API Services**. Khi chưa bật, dữ liệu chỉ tồn tại trong phiên chơi thử. Roblox khuyên không bật mục này cho game đã mở công khai, vì Studio dùng chung dữ liệu với người chơi thật; hãy tắt đi trước khi phát hành.

Cần kiểm tra bằng mắt trong Studio: âm thanh, hoạt ảnh, hiệu ứng hạt, tốc độ khung hình trên điện thoại.

## 2. Nội dung

| Mục | Số lượng |
|---|---|
| Thế giới mở | Thị trấn + 10 vùng + 2 ốc đảo trên một khối đất liền, có núi viền xung quanh; giữa các vùng là đất hoang, hồ, 26 cảnh lẻ, 5 làng, 5 trạm nghỉ, 5 tháp canh và 14 phế tích |
| Bến câu / thú cưỡi | 13 bến câu bên hồ, 13 chuồng / 5 loại thú cưỡi (ngựa con miễn phí, 4 loại mua bằng vàng) |
| Địa danh ẩn | 30 |
| Rương | Mỗi vùng luôn có 4 rương trên đất liền và 1 ngoài đảo nhỏ, chỗ ngẫu nhiên; mở xong thì mất, 60–180 giây sau có rương mới ở chỗ khác |
| Chặt cây / hầm mỏ / câu cá | 12 cây mỗi vùng / 10 hầm mỏ, mỗi vùng một hầm / 44 loài cá; 6 bậc rìu, cuốc, cần câu; mỗi nghề tối đa cấp 30; xem ở Menu ⟩ Gathering |
| Người câu cá | 13, mỗi bến một người ngồi trên cầu: mua cá, bán cần câu. Nút câu chỉ hiện khi đứng sát nước |
| Quái thường / boss / mini-boss | 40 / 10 / 10; mỗi vùng có một khu boss riêng theo chủ đề; mỗi boss vùng 4 chiêu riêng và màn ra mắt khi bước vào lúc chưa ai đánh |
| Nhân vật | 14 = 3 khởi đầu (kiếm, cung, phép; chọn 1 khi vào game, chỉ chọn một lần) + 11 trong gacha; mỗi nhân vật có hệ, kiểu đánh và 4 chiêu riêng |
| Hệ / kiểu đánh | 7 hệ khắc nhau / 10 kiểu |
| Pet / loại trứng | 110 / 29; mỗi vùng bán 2–3 loại trứng ở khu chợ của vùng |
| Khu chợ | 10, mỗi vùng một khu cạnh trại: trứng, vũ khí, vật phẩm của vùng, lò rèn quay bộ trang bị của vùng và bàn chế đồ |
| Quặng / đá quý | 10 / 10, mỗi vùng một loại: quái thường 30% rơi 1 quặng, tinh nhuệ 3–5, boss 8–12 quặng và 1–2 đá quý; Dungeon, Raid, Tower cũng rơi |
| Chế đồ | 20 vũ khí chỉ chế mới có (mỗi vùng 2) và 6 món trang bị của mỗi vùng, chọn đúng món cần; Standard ra Rare–Legendary, Masterwork ra Epic–Mythic |
| Travelling Market | Xe hàng ghé ngẫu nhiên một đảo 5 phút, nghỉ 7–13 phút; bán quặng, vé, thuốc và 6 dòng vũ khí riêng |
| Vũ khí | 21 bán ở khu chợ các vùng + 6 chỉ có ở Travelling Market + 9 chỉ nhận từ nhiệm vụ + 10 chỉ rơi từ boss + 3 từ raid + 5 ở các mốc tầng của tháp; + 20 chế từ quặng; nâng cấp tới +15 bằng vàng, quặng, gỗ, đá quý, Upgrade Stone, Boss Core; số lượng tuỳ món, độ hiếm, vùng và cấp |
| Trang bị & phụ kiện | 10 bộ theo vùng + 3 bộ riêng của dungeon, raid, tháp; mỗi bộ 6 ô |
| Cổng checkpoint | 13: thị trấn, 10 vùng, 2 đảo nhỏ; tới gần để mở khoá, sau đó dịch chuyển qua bảng Portals |
| Nhiệm vụ cốt truyện | 35: 3 nhiệm vụ hướng dẫn tự nhận, từ nhiệm vụ 4 nhận ở NPC trong trại từng vùng; xong thì tự trả thưởng, muốn bỏ thì bấm Abandon. NPC còn giao nhiệm vụ săn quái lặp lại |
| Cấp nhân vật | Mỗi nhân vật có cấp, điểm chỉ số và vũ khí cầm riêng, tối đa 330; đổi nhân vật là hồi sinh với cấp của nhân vật đó |
| Nâng cấp chiêu | Mỗi chiêu 10 cấp, 4 bậc hiệu ứng (I, II, III, MAX) |
| Thành tựu | 28, tổng 95 bậc thưởng |
| Chế độ | Dungeon (5 phòng, 3 độ khó), Raid (3 trùm, tối đa 8 người), Endless Tower (rơi đồ từng tầng), Boss Challenge (3 độ khó), Boss Rush, PvP Arena, AFK Realm (đảo riêng, chỉ có thưởng khi còn ở trong game) |
| Sự kiện ngẫu nhiên | 10 loại, cách nhau 3–6 phút |

Ngoài ra có trao đổi giữa người chơi, PvP tự nguyện (mặc định tắt), bảng xếp hạng, quà ngày.

## 3. Điều khiển

| Phím | Tác dụng |
|---|---|
| Chuột trái (giữ) | Đánh về phía con trỏ |
| Z X C V | Chiêu (V là chiêu riêng của nhân vật): giữ phím để hiện vạch ngắm theo chuột, thả ra để tung |
| T (nút AUTO) | Tự đánh: tìm quái gần nhất (ưu tiên quái của nhiệm vụ), giữ khoảng cách theo kiểu đánh, tung chiêu, né vòng báo đòn, tự chạy đi nhận nhiệm vụ khi đủ cấp, không tự uống thuốc, máu thấp thì lùi ra hồi rồi đánh tiếp, tự sang phòng kế trong dungeon. Tự di chuyển thì AUTO nhường quyền điều khiển |
| H | Uống bình máu |
| Shift | Chạy nhanh |
| Q (nút DASH) | Lướt |
| Space hai lần | Nhảy đôi |
| E | Tương tác, chặt cây, đào đá |
| F | Câu cá: quăng cần khi đứng gần nước, giật khi cá cắn |
| K (nút Checkpoint) | Về cổng checkpoint của đảo đang đứng, chưa mở thì về cổng đã mở gần nhất |
| B | Lên, xuống thú cưỡi (mua ở chuồng cạnh bến câu) |

Điện thoại: dùng các nút trên màn hình, mở các mục khác bằng nút Menu. Giữ nút chiêu rồi kéo để ngắm, thả ra để tung, kéo về giữa nút để huỷ; chạm nhanh thì chiêu nhắm vào quái gần nhất.

## 4. Chỉnh sửa

Mọi con số nằm trong `src/shared/Config/`:

| Muốn đổi | File |
|---|---|
| Mã quà, quà online, thưởng bạn bè | `Social.luau` |
| Sự kiện ngẫu nhiên, thời gian chờ | `Events.luau` |
| PvP: sát thương tối đa, thưởng, thời gian khoá | `Pvp.luau` |
| Hệ, kiểu đánh, chiêu | `Elements`, `Styles`, `Skills` (chiêu cuối ở `Heroes`) |
| Nhạc nền (`MusicId`), cấp tối đa | `Game.luau` |
| Tỉ lệ gacha | `Gacha.luau` |
| Tỉ lệ đồ rơi từ boss | `Drops.luau` |
| Thành tựu | `Achievements.luau` |
| Vũ khí, vật phẩm thưởng của nhiệm vụ | `Quests.luau` |
| Quái, vũ khí, pet, nhân vật | `Enemies`, `Weapons`, `Pets`, `Heroes` |
| Chế độ chơi, AFK | `Modes.luau` |
| Đồ rơi của Dungeon, Raid, Tower; trùm raid | `Spoils.luau`; `Raids.luau` |
| Cổng checkpoint | `Checkpoints.luau` |
| Thú cưỡi | `Mounts.luau` |
| Quặng: tỉ lệ rơi, công thức chế đồ | `Craft.luau` |
| Nguyên liệu nâng cấp theo từng loại đồ | `Upgrade.luau` |
| Chặt cây, hầm mỏ, câu cá, dụng cụ; loài cá | `Gather.luau`; `Fish.luau` |
| Rương ngẫu nhiên | `Chests` trong `Explore.luau` |
| Chiêu của boss vùng | `BossSkills.luau` |
| Khu chợ từng vùng; Travelling Market | `Markets.luau`; `Merchant.luau` |
| Cấp chiêu: sức mạnh, giá | `SkillLevels.luau` |
| Thời tiết gọi boss; giờ boss hồi | `Weather.luau`; `BossRespawn` trong `Game.luau` |

Thêm mã quà:

```lua
Social.Codes = {
	UPDATE1 = { Gems = 200, Items = { heroticket = 2 }, Expires = os.time({ year = 2027, month = 3, day = 1 }) },
}
```

Thưởng khi vào nhóm: điền `Social.GroupId`. Sửa code xong thì build lại (cần [Rojo](https://rojo.space)):

```bash
rojo build -o build/SpiritBeastRealm.rbxl
```

Trên Linux có thể dùng `bash tools/setup.sh` (tải công cụ), `bash tools/build.sh` (kiểm tra kiểu và build) và `bash tools/test.sh` (chạy bộ test). Ghi chú để làm tiếp nằm ở `CLAUDE.md`.

Cập nhật game đã đăng: mở file mới trong Studio → **Tệp → Đăng dưới dạng** → chọn game này → chọn place hiện tại → **Ghi đè**.

## 5. Thu hút người chơi

### Đã có sẵn trong game

- **Phút đầu tiên:** có đủ vàng ấp trứng ngay, chấm đỏ kèm khoảng cách bám theo mục tiêu nhiệm vụ.
- **Quay lại mỗi ngày:** quà 7 ngày, quà online 5–90 phút, cuối tuần x2.
- **Rủ bạn:** +10% vàng và XP cho mỗi người bạn cùng server (tối đa 50%), thưởng mời bạn cho cả hai.
- **Cả server cùng chơi:** sự kiện ngẫu nhiên (xâm lăng, mưa sao băng, trùm nổi loạn, săn slime vàng...), boss thế giới, PvP.
- **Đo lường:** phễu 8 bước cho người mới, xem ở Creator Hub ⟩ Analytics. Bước nào tụt nhiều thì sửa bước đó trước.

### Việc cần làm khi phát hành

0. **Tên game.** [Unverified] Tôi chưa kiểm tra tên "Spirit Beast Realm" đã có ai dùng trên Roblox chưa. Muốn đổi thì sửa `Title` trong `Game.luau` và chữ ở `Main.client.luau`.
1. **Độ tuổi người chơi.** Theo tài liệu Roblox, game mới chỉ mở cho người đã kiểm tra độ tuổi từ 16 trở lên, không mất phí. Để mở cho người dưới 16 tuổi (cả nhóm 5–8 và 9–15) cần đủ: xác minh tài khoản (từ 18 tuổi dùng giấy tờ tuỳ thân), bật xác minh 2 bước, trả lời toàn bộ Content Ratings Questionnaire, có gói Roblox Plus/Premium từ 2 tháng liên tục **hoặc** trả phí 1.000 Robux (có thể hoàn lại), và đạt 100 lượt chơi của người chơi tích cực trong 60 ngày. [Điều kiện](https://create.roblox.com/docs/production/publishing/kids-and-select)
2. **Icon và thumbnail.** Tỉ lệ bấm vào chơi là một trong các tín hiệu quan trọng nhất của mục đề xuất. Thumbnail nên là 1920×1080. Dùng ảnh chụp thật trong game. [Cách Roblox đề xuất game](https://create.roblox.com/docs/discovery)
3. **Giữ chân 3 phút đầu.** Tỉ lệ thoát trong 60 giây và trong 61–180 giây là tín hiệu xấu. Hãy nhờ 5–10 người chưa biết game chơi thử và quan sát họ kẹt ở đâu.
4. **Bật dịch tự động.** Đặt ngôn ngữ gốc là tiếng Anh rồi bật các ngôn ngữ khác, gồm cả tiếng Việt (có trong danh sách hỗ trợ). [Hướng dẫn](https://create.roblox.com/docs/production/localization/automatic-translations)
5. [Speculation] **Video ngắn** (TikTok, Shorts, Reels): quay cảnh mở trứng hiếm, hạ boss, quay ra nhân vật Mythic; để mã quà trong mô tả.
6. [Speculation] **Cập nhật đều** mỗi 1–2 tuần, mỗi lần một mã quà mới và một nội dung mới.

### Nếu bán kim cương bằng Robux

Hiện game không bán gì. Khi bán kim cương, gacha và trứng trở thành vật phẩm ngẫu nhiên trả phí và phải theo [quy định của Roblox](https://create.roblox.com/docs/production/monetization/paid-random-items):

- công bố tỉ lệ của **từng kết quả**, tổng đúng 100%, cập nhật khi có thuốc may mắn hoặc bảo hiểm. Bảng hiện tại mới công bố theo độ hiếm nên **chưa đủ**;
- chặn người dùng có `ArePaidRandomItemsRestricted`:

```lua
local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
if not ok or policy.ArePaidRandomItemsRestricted then
	return false, "This feature isn't available in your region"
end
```

- kiểm tra thêm `IsPaidItemTradingAllowed` cho phần trao đổi.

## 6. Thư viện

[ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) (Apache-2.0), giấy phép ở `src/server/Packages/ProfileStore.LICENSE.txt`.
