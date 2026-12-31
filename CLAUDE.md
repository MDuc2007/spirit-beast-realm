# Spirit Beast Realm — ghi chú để làm tiếp

Game Roblox viết bằng Luau, đóng gói bằng Rojo. Chữ trong game bằng **tiếng Anh**; trả lời chủ dự án bằng **tiếng Việt**.
Phiên làm việc gốc: https://claude.ai/code/session_01CufZFkwvCf49p3tdTRtoui (toàn bộ lời trao đổi: `docs/nhat-ky-phien.md`)

## Chủ dự án muốn gì
- Lối chơi grind: lên cấp, cửa hàng, pet, trang bị, gacha, trao đổi, nhiều người chơi, khám phá, boss, AFK, nhiều chế độ.
- Phong cách hoạt hình **khối pixel 3D**, cảm giác như Anime Fighters / Blox Fruits, nhiều animation đẹp.
- **Không có biển** (đổi ngày 31/12/2026): cả thế giới là **một khối đất liền**, vùng nào cũng đi bộ tới được, có núi viền ngoài cùng, vẫn giữ sông, hồ, thác. Bản đồ là **thế giới mở, không xếp vòng tròn**, và **to hơn bản 14**. Có **nút dash** dễ thấy. **Không có rebirth**. Có sự kiện ngẫu nhiên theo thời gian.
- Mỗi nhân vật có **hệ, kiểu đánh và bộ chiêu riêng**. Có PvP. Giao diện **gọn**, ít nút.
- **Quest**: vài nhiệm vụ đầu tự nhận, sau đó nhận ở **NPC**; làm xong **tự nhận thưởng**, không bấm nút.
- **Trứng, vũ khí, đồ bán và lò quay nằm ở khu chợ của từng đảo**, mỗi đảo 2–3 loại trứng. **Travelling Market** ghé ngẫu nhiên các đảo. **Bag chỉ hiện đồ đang có**.
- **Mỗi đảo một loại quặng** rơi từ quái và boss của đảo đó; quặng dùng để **chế vũ khí, giáp** và **nâng cấp trang bị**.
- **Quái và boss phải trâu, đánh đau** so với nhân vật cùng cấp, quái cũng có chiêu; **vàng từ quái và nhiệm vụ ít**. Rời dungeon thì về **đúng cổng đã đi vào**.
- **AUTO chỉ đánh quái của nhiệm vụ đang nhận**, tự thoát vật cản và nước, **chỉ dịch chuyển khi sang đảo khác đã mở cổng, còn lại đi bộ hoặc cưỡi thú** (đổi ở bản 18), tự đóng bảng cổng, tự sang đảo mới khi đủ cấp. Nhiệm vụ nhận từ NPC **huỷ được**; ba nhiệm vụ đầu chỉ dạy cách chơi, **sau đó chỉ có nhiệm vụ đánh quái và đánh boss**. **AUTO: có boss và đủ cấp thì nhận nhiệm vụ boss, không thì săn quái hợp cấp.**
- Thuyền đã đổi thành **thú cưỡi**: mua ở **chuồng** cạnh bến câu của mỗi vùng, không bán trong shop. Ai đã mua thuyền thì có con thú tương ứng.
- AUTO có thêm **tự khai thác** (chặt cây, đào mỏ, câu cá), bật trong bảng Gathering. Chủ dự án chọn **không thêm chiêu mới** (31/12/2026).
- Bản thường phải **hết dạng khối pixel** (bản 14 làm được một phần: nhân vật, quái mới vát cạnh, mặt đất còn bậc).
- Có **bản đồ nhỏ ở góc** và **nút về checkpoint**. Chiêu **nâng cấp được**. Boss có **giờ hồi**, một số đảo cần **thời tiết** mới ra boss, có thông báo và hiệu ứng khi người chơi đi vào.
- **Map rộng**, khu chợ bán trứng thoáng, đồ không chen nhau. Thông báo boss, sự kiện **chỉ để báo, không có nút dịch chuyển**. **Chết trên đảo nào thì hồi sinh ở khu trứng của đảo đó**.
- **Mỗi nhân vật có cấp riêng**, nhân vật mới bắt đầu từ cấp 1. **Đổi nhân vật là hồi sinh lại** bằng nhân vật mới với cấp hiện tại của nó.
- Nhân vật trong game **luôn mang hình nhân vật đang dùng**, không dùng avatar của tài khoản.
- Người mới **chọn 1 trong 3 lối đánh khởi đầu**: kiếm, cung, phép, và **chỉ chọn một lần**. Đánh boss có **rơi item**. Map đẹp, hơi chân thực nhưng vẫn khối pixel.

## Thư mục
| Chỗ | Có gì |
|---|---|
| `src/` | Mã nguồn game |
| `build/` | File `.rbxl` để mở bằng Studio; `-beta` là bản đăng đầu tiên, giữ để quay lại; `-pixel` là bản giao diện pixel, không có đuôi là bản giao diện thường |
| `marketing/` | Icon, thumbnail, background, logo |
| `preview/` | Ảnh dựng giao diện và các đảo |
| `tools/` | Công cụ build, test, dựng ảnh |
| `docs/` | Nhật ký phiên |

## Tình trạng ngày 31/12/2026
- Bản đang chạy trên Roblox: **phiên bản 19** của place `131162456596098` (game `10796300760`), đăng ngày 31/12/2026 bằng `tools/publish.sh`, là file `build/SpiritBeastRealm.rbxl` (**bản giao diện thường**). Phiên bản 13 là bản trước đó, khôi phục được trong lịch sử phiên bản.
- **Chủ dự án đã chọn bản giao diện thường (29/12).** Bản pixel giữ ở `build/SpiritBeastRealm-pixel.rbxl` để sau đổi lại; `tools/build.sh` luôn tạo cả hai file từ chung mã nguồn, chỉ khác module `Shared.Look`. Muốn đổi thì đăng file đó.
- Đợt sửa gần nhất (30/12): khu chợ riêng ở 6 vùng (17 loại trứng, vũ khí, lò rèn), Travelling Market; NPC giao nhiệm vụ, tự trả thưởng; Bag chỉ hiện đồ đang có; bản đồ nhỏ và nút Checkpoint (K); nâng cấp chiêu tới cấp 10; giờ boss hồi theo đảo, Sandstorm / Blizzard / Void Storm gọi boss ở sa mạc, tuyết, pha lê, cảnh boss xuất hiện; sửa icon thiếu; sửa lỗi vào game hiện avatar tài khoản thay cho nhân vật đang dùng.
- **Bản 15, đã đăng** (31/12, bộ test chạy đủ, đạt hết sau khi đăng): bỏ biển, thế giới một khối đất liền, `Zones.Grow` từ 1,5 lên 2; thú cưỡi thay thuyền; AUTO tự khai thác. Mới chạy trong bộ giả lập, chưa xem trong Roblox thật, chưa đo trên điện thoại.
- **Bản 19** (01/01/2027): đổi nhân vật là **bỏ hết nhiệm vụ đang nhận** (chủ dự án yêu cầu; `clearQuests` trong `CharacterService`), trừ phần hướng dẫn; AUTO rời đảo quá cấp nhân vật đang dùng (`onward`, `hunting`, `jobs` trong `AutoFight`). Đánh tay ở đảo quá cấp vẫn có thưởng. AUTO nhận nhiệm vụ boss chỉ khi đúng đảo, boss có mặt, hơn cấp boss không quá `BOSS_BAND` = 5 (`fits`, `base`, `throne`, `release`).
- **Bản 18** (01/01/2027): AUTO dịch chuyển khi sang đảo khác đã mở cổng (`cross` trong `Controllers/AutoFight`); màn dịch chuyển phủ kín màn hình (`SizeConstraint.RelativeXX`, không dùng `UIAspectRatioConstraint` vì nó ép hình không vượt khung cha); admin chỉ còn một tài khoản do chủ dự án chỉ định.
- **Bản 17** (31/12): AUTO không tự dịch chuyển (bản 18 đã đổi), tự nhảy, vòng vật cản, dò đường ra khỏi góc kín, bơi vào bờ; bảng Portals và màn dịch chuyển mới; hình nhân vật trên bản đồ nhỏ nhỏ hơn; nhiệm vụ boss ở NPC, AUTO ưu tiên nhận khi boss có mặt và đủ cấp; hướng dẫn tách khỏi nhiệm vụ của đảo, bỏ qua được. Ngắm chuột lấy điểm trên mặt phẳng ngang chân (`Combat.pointer`), giữ mặt theo hướng ngắm (`hold`, `keep`); đòn vòng đỏ bù độ trễ mạng; lệnh admin trong chat. Phần thoát kẹt và bật khỏi nước mới chạy trong giả lập, chưa thấy trong Roblox thật.
- **Bản 16** (31/12): 4 vùng mới `swamp` (155–200), `sakura` (200–240), `thunder` (240–285), `sky` (285–330), `MaxLevel` 330; 16 quái, 4 boss, 28 vũ khí, 4 bộ trang bị, 44 pet, 12 trứng, 16 cá, nhiệm vụ 21–35, bậc dụng cụ thứ 6; đất hoang có bầy quái, 10 mini-boss, 29 điểm làng, trạm nghỉ, tháp canh, phế tích; Boss Rush 10 boss. Chưa có raid mới. Độ khó và tỉ lệ rơi của vùng mới, mini-boss mới đo bằng giả lập.
- **Phiên bản 14** (31/12): rời dungeon, raid, tháp thì về cổng đã vào; quái, boss trâu và đau hơn, quái có chiêu riêng; vàng giảm; AUTO chỉ đánh quái của nhiệm vụ, tự thoát chỗ kẹt, tự đi thuyền sang đảo mới; huỷ nhiệm vụ; ba nhiệm vụ đầu là hướng dẫn (nhận nhiệm vụ, mở trứng, chế đồ); thẻ báo mở đảo mới; thợ đóng thuyền ở 9 bến; cây, đá, trứng, cổng, bọt nước, màn chuyển cảnh thành hình tròn; nhân vật, quái, pet, vũ khí được vát cạnh nhưng vẫn còn góc cạnh; mặt đất vẫn là các bậc phẳng; rương ra quặng, ít vàng, ít kim cương, ít kinh nghiệm; màn tải sáng hơn. Nhân vật và quái dùng nhiều khối hơn trước (nhân vật khoảng 360, quái khoảng 266), chưa đo trên điện thoại thật.
- **Phiên bản 13** (30/12): màn hình tải mới (hoàng hôn, đảo bay, ba nhân vật khởi đầu, thanh phần trăm, mẹo chơi); người câu cá ngồi ở 9 bến mua cá và bán cần, nút câu chỉ hiện khi sát nước, bấm lần đầu là cầm cần, lần sau mới ném; người chơi gục hoặc bỏ đi thì boss giữ nguyên máu 3 phút; bản đồ nhỏ hiện mặt nhân vật đang dùng, bỏ chấm chỉ dẫn; bấm tên người trong World Map thì chấm bám đúng người đó; NPC đang giữ nhiệm vụ cốt truyện có bong bóng "!" to, cột sáng vàng và dấu "!" vàng bám trên màn hình; AUTO tự chạy đi nhận nhiệm vụ khi đủ cấp, tự tới chỗ quái, **không tự uống thuốc nữa**; cảnh lên cấp và thẻ LEVEL UP mới.
- **Phiên bản 12** (30/12): chiêu 1 của tướng cận chiến không còn lướt, lướt không bị hất lên hay ngã; 14 tướng chiêu khác nhau, hiệu ứng mượt, hồi chiêu ngắn hơn; phim ra mắt riêng cho 5 tướng hiếm nhất; rương hiện ngẫu nhiên, mở xong thì mất; 6 boss vùng mỗi con 4 chiêu riêng (chiêu thứ tư khi dưới nửa máu) và màn ra mắt khi bước vào sân lúc chưa ai đánh; chấm đỏ theo dõi mục tiêu thay mũi tên; quái và boss trâu, đánh đau hơn theo cấp; AUTO làm lại; chặt cây, hầm mỏ, câu cá, dụng cụ, cấp nghề; nâng cấp đồ tốn nhiều loại nguyên liệu tuỳ món. Cân bằng (máu quái, giá nâng cấp) mới đo bằng mô phỏng, chưa có người chơi thật thử.
- **Phiên bản 11** (30/12): cả thế giới dài và rộng gấp 1,5 (diện tích khoảng 2,25 lần), nhà cửa, quái, đường và thị trấn giữ nguyên cỡ, cây đá gấp 1,5, quái nhiều hơn 1/3; khu chợ mỗi đảo bán kính 42 (trước là 26), giữa sân trống, trứng xếp riêng ở phía sau; bỏ nút dịch chuyển trong mọi thông báo và bảng boss, sự kiện (bảng World Events còn nút chỉ đường; cửa sổ Travelling Market vẫn còn nút dịch chuyển); chết trên đảo nào hồi sinh ở khu trứng đảo đó, chưa mở cổng cũng được. Tốc độ thuyền chưa đổi.
- **Phiên bản 10** (30/12): vẽ lại 14 nhân vật, 46 vũ khí, 9 bộ trang bị, vật phẩm, 17 loại trứng, 26 quái, 9 boss, hiệu ứng chiêu, trại, chợ, thị trấn, cây cỏ, mặt đất, ánh sáng từng vùng. Bấm đổi nhân vật một lần là đổi (trước đây bị từ chối khi vừa bị quái đánh hoặc vừa đổi xong). Chỉ đường làm lại: chấm trên bản đồ nhỏ, ghim nhỏ ở đích, vạch dưới chân chỉ hiện vài giây.
- **Phiên bản 9** (30/12): mỗi vùng một loại quặng và một loại đá quý, rơi từ quái, boss, Dungeon, Raid, Tower; bàn Crafting Table ở 6 khu chợ chế 12 vũ khí riêng và chọn từng món giáp, phụ kiện (Standard, Masterwork); nâng cấp vũ khí, trang bị bằng quặng thay cho Upgrade Stone, đá quý thay cho Boss Core. Số quặng mỗi công thức tính từ công thức kinh nghiệm, chưa có người chơi thật thử.
- **Phiên bản 8** (30/12): mỗi nhân vật có cấp, kinh nghiệm, điểm chỉ số và vũ khí cầm riêng; đổi nhân vật là hồi sinh với cấp của nhân vật đó. Người chơi cũ: nhân vật đang dùng giữ nguyên cấp, các nhân vật khác bắt đầu từ cấp 1. Pet, trang bị, tiền, vũ khí đã có, cấp chiêu vẫn như cũ.
- **Chưa xem được trong Roblox thật**: máy tính ẩn bảng người chơi của Roblox cho khỏi đè bản đồ nhỏ, bấm Tab thì hiện lại; tốc độ khung hình trên điện thoại yếu; sương và ánh sáng lúc bão.
- Đợt trước (29/12): hai bản giao diện, bộ icon 2D mới (bản thường); màn chọn tướng khởi đầu sáng, chọn một lần; mọi thông báo ở mép trên màn hình; bảng QUEST và BOUNTY ghi rõ việc cần làm, nơi làm, từng phần thưởng; chiêu ngắm bằng chuột (máy tính) hoặc giữ nút rồi kéo (điện thoại), không tự ngắm vào người chơi, mỗi chiêu có tầm gần, vừa hoặc xa; mỗi đảo có khu boss riêng (Royal Slime Pond, Withered Hollow, Pharaoh's Court, Frozen Throne, Dragon's Maw, Void Altar); hiệu ứng chiêu làm lại, có viền đậm và khối tròn, nhọn; nút AUTO viết lại (tự tìm quái, giữ khoảng cách, né vòng báo đòn, uống máu, tự qua phòng trong dungeon); dữ liệu người chơi và bảng xếp hạng về ban đầu từ phiên bản 6 (kho `PlayerData_v2`, `Board_%s_v2`; kho cũ vẫn còn).
- Đợt trước (29/12): ba chế độ để farm đồ. **Dungeon** 5 phòng có cửa, bẫy, rương, hạng S/A/B, 2 mạng; **Raid** 3 trùm khổng lồ (cấp 20, 65, 140) tối đa 8 người, 3 mạng, có khiên pha lê, thiên thạch, nổ cả sân; **Endless Tower** rơi đồ từng tầng, chọn tầng bắt đầu, vũ khí ở tầng 15/35/60. Thêm 3 bộ trang bị riêng (Delver, Titan, Skybound), 6 vũ khí, 2 thành tựu; bảng Game Modes ghi đồ rơi kèm tỉ lệ.
- Đợt trước (29/12): cổng checkpoint ở thị trấn, 6 vùng và 2 đảo nhỏ; tới gần là mở khoá, sau đó dịch chuyển qua bảng Portals; hồi sinh ở cổng của đảo đang đứng. Người chơi cũ giữ các đảo đã tới.
- Đợt trước (29/12): nâng cấp vũ khí tới +15 và phát sáng ở +5/+10/+15; 5 vũ khí chỉ nhận từ nhiệm vụ, 6 chỉ rơi từ boss; vật phẩm Boss Core; 19 thành tựu; thẻ báo và huy hiệu số khi có sự kiện hoặc boss, bảng Bosses có nút chỉ đường; màn ra mắt toàn màn hình khi quay trúng nhân vật Epic trở lên (pet, trang bị từ Legendary), cột sáng trong thế giới từ Legendary; AFK thành chế độ riêng trên đảo riêng, bỏ thưởng khi thoát game.
- Đợt trước (29/12): đồng cỏ, rừng, sa mạc, tuyết liền đất với nhau; núi lửa, pha lê và 2 đảo nhỏ tách ra giữa biển; mỗi vùng có một bến cảng; 5 loại thuyền tự lái được, có tự lái, chở bạn, đồ trôi trên biển. Chỉ còn 1 cầu (thị trấn – đồng cỏ).
- Đợt trước (29/12): đổi bản đồ từ vòng tròn sang thế giới mở (thị trấn ở góc đông nam, các vùng trải chéo lên tây bắc, 2 đảo dừng chân, 16 đảo hoang, 4 rương ngoài biển), vẽ lại cửa sổ World Map theo bờ biển thật, nút DASH to trên PC và điện thoại.
- Đợt trước (28/12): chọn lối đánh khởi đầu, đồ rơi từ boss, map có sông, thác, hồ, cỏ hoa, đèn đêm; sửa lỗi chế độ AFK tự tắt khi mạng chậm.
- Chưa ai xác nhận game chạy đúng trong Roblox thật. Việc cần làm trước tiên: xem ảnh chụp trong game và bảng Output.
- Tên place mà Roblox trả về lúc đăng: "Spirit Beast Realm".

## Sửa ở đâu
| Muốn sửa | File |
|---|---|
| Nhân vật, chiêu, hệ, kiểu đánh | `src/shared/Config/Heroes`, `Skills`, `Elements`, `Styles` |
| Độ rộng của cả thế giới | `Zones.Grow`, `Zones.Shift` trong `Config/Zones`. Mọi toạ độ ghi trong bảng của Zones, Explore, WorldMap là **khung gốc**; vị trí thật = gốc × Grow + Shift, đổi bằng `Zones.at(x, z)`. Nhà cửa, quái, đường, thị trấn giữ nguyên cỡ. `WorldMap.Cell` phải chia hết cho 4, `Shift` là bội của 2 ô |
| Chỗ hồi sinh khi chết | `fellIn`, `homeOf` trong `Services/CharacterService`; điểm đứng ở khu trứng là `Yard` trong `Config/Markets`. Thị trấn, ốc đảo: như cũ (cổng đã mở hoặc thị trấn) |
| Khu chợ từng vùng: tên, người bán, bán gì | `Config/Markets` (vũ khí và trứng tự gom theo trường `Zone`); hình ở `src/server/World/Market`; máy chủ kiểm tra đứng gần ở `Services/MarketService`; chữ "bán ở đâu" và nút chỉ đường ở `UI/Source` |
| Quặng, đá quý và chế đồ | tên, màu ở `Config/Items` (các món có `Zone`); tỉ lệ rơi, công thức, tỉ lệ độ hiếm ở `Config/Craft`; vũ khí chế được là các món có `Craft` trong `Config/Weapons`. Rơi từ quái và boss ở `Services/DropService`, trong Dungeon / Raid / Tower ở `Config/Spoils`; chế đồ ở `Services/CraftService`; nguyên liệu nâng cấp ở `Config/Upgrade`. Cửa sổ `UI/Windows/Craft`, nâng cấp ở `UI/Windows/Gear`; bàn chế đồ là `bench` trong `World/Market`; icon ở `lump`, `jewel` trong `UI/Icons` |
| Chặt cây, hầm mỏ: vật liệu, máu cây đá, thời gian mọc lại, dụng cụ, cấp nghề | `Config/Gather`; luật ở `Services/GatherService`; cửa hầm và hang ở `src/server/World/Caves` (hang nằm ở X 3200, Y 330, ngoài `World`); hình cây, đá, rương, rìu, cuốc, cần, phao ở `Models/GatherModels`; vẽ, rung, đổ ở `Controllers/Gather`; dáng vung ở `MotionClips` (`chop`, `mine`, `cast`, `fish`, `reel`); cảnh tối trong hang là `SCENES.cave` ở `Controllers/Ambience` |
| Câu cá: loài cá, cỡ, giá, độ khó, tỉ lệ | loài ở `Config/Fish`, luật và tỉ lệ ở `Config/Gather` (`Fishing`); `Services/FishService`; dây, phao, bấm nút ở `Controllers/Fishing`; nút và thanh kéo ở `UI/Fishing`; hình cá ở cuối `UI/Icons` (4 dáng, 2 màu mỗi loài) |
| Bảng Gathering (dụng cụ, sổ cá) | `UI/Windows/Gather` |
| Rương ngẫu nhiên trên đảo | số rương, loại, tỉ lệ, thời gian hiện lại ở `Chests` trong `Config/Explore`; `Services/ExploreService`; hình ở `GatherModels.chest`, cảnh mở ở `Controllers/Gather` |
| Thêm một loại thông báo mạng mới | phải khai tên trong bảng `EVENTS` của `src/shared/Net`, thiếu thì máy người chơi đứng ở màn tải |
| Travelling Market: giờ ghé, hàng, giá | `Config/Merchant`; vũ khí riêng là các món có `Merchant` trong `Config/Weapons`; `Services/MerchantService`; xe và khinh khí cầu ở `World/Caravan`; cửa sổ `UI/Windows/Merchant` |
| Nhiệm vụ boss: thưởng, cấp cần; AUTO chọn boss | `Boss`, `huntCount` trong `Config/Quests`, `F.bountyReward`, `TakeHunt` trong `QuestService` (dùng chung khoá `Bounty` với săn quái); AUTO ở `throne`, `release` trong `Controllers/AutoFight`; thử: `"auto boss"` |
| NPC giao nhiệm vụ, số nhiệm vụ đầu tự nhận | `Givers`, `Starters`, `HuntCount` trong `Config/Quests`; `Services/QuestService`; cửa sổ `UI/Windows/Npc`; biển trên đầu NPC và thông báo xong nhiệm vụ ở `Controllers/Story` |
| Người bán, trứng, pet đứng yên trong thế giới | máy chủ đánh dấu bằng `Build.figure`, máy người chơi vẽ ở `Controllers/Figures` (không tính vào số khối) |
| Nâng cấp chiêu: sức mạnh mỗi cấp, giá, bậc | `Config/SkillLevels` (đọc chiêu đã tính cấp bằng `F.skills(data, heroId?)`); `Services/SkillService`; cửa sổ `UI/Windows/Skills`; hiệu ứng thêm theo bậc ở `Controllers/SkillRank`; lưu ở `SkillLv` |
| Cấp riêng của từng nhân vật, đổi nhân vật | `Level, Xp, StatPoints, Stats, Weapon` trong dữ liệu là của nhân vật **đang dùng**; nhân vật khác cất ở `HeroLv[id]` (`ProgressService.swapHero`). Đọc cấp một nhân vật bằng `F.heroLevel(data, id)`; những gì của chung tài khoản (giá hàng, trứng, lò rèn, thuyền, trao đổi, quà ngày, thành tựu, nhiệm vụ cấp, bảng xếp hạng) dùng `F.topLevel(data)`. Hồi sinh ở `changeHero`; các lúc không được đổi (trong phòng, AFK, PvP) ở `heroBlock`; vừa bị quái đánh thì đổi được nhưng giữ phần trăm máu; client hỏi `CanEquipHero` trước khi phủ màn hình trong `Services/CharacterService`; màn chuyển cảnh ở `UI/HeroSwap`, `UI/Wipe` |
| Chỉ đường (nút Guide) | Chấm đỏ bám mục tiêu và dấu "!" vàng bám NPC đang giữ nhiệm vụ: hình, né nút HUD, bám mép màn hình, vòng dưới chân ở `UI/Tracker` (`NEAR`, `NAMED`); bám vào đâu, cao bao nhiêu ở `choose` trong `Controllers/Guide` (ra `Guide.Mark`, dấu vàng là `Guide.Call`), trong phụ bản là `Rooms.point`; bám một người cụ thể: `Guide.person(vùng, mã)`; tìm đường ở `Controllers/Router` (A*, tránh nước, vách, công trình); lựa chọn bật tắt lưu ở `Settings.Guide` (dấu vàng luôn hiện). Không còn mũi tên, vạch dưới đất |
| Tạo nhân vật lúc vào game và hồi sinh | `spawn`, `onCharacter` trong `Services/CharacterService`. Roblox chạy `CharacterAdded` **trước** khi gắn ngoại hình, nên việc gì cần nhân vật đã xong thì nối vào `CharacterService.Spawned` |
| Danh sách người trong từng vùng (ai, làm gì, đứng đâu), người câu cá ở bến | `Config/Folk`; chỗ đứng là attribute `Guide_<mã>_<vùng>` trên Workspace do `Services/WorldService` ghi; hình người câu cá ở `angler` trong `World/Lakes`, dáng ngồi là loại `sitter` trong `Controllers/Figures`; cửa hàng ở `UI/Windows/Angler`; máy chủ kiểm tra đứng gần ở `GatherService.away` |
| Biển "!", cột sáng trên NPC giao nhiệm vụ | `sign` trong `Controllers/Story` |
| Cảnh lên cấp; thẻ LEVEL UP | `Controllers/LevelFx`; `UI/LevelCard` |
| Màn hình tải: cảnh, bước tải, mẹo chơi | `UI/Dawn` (bản thường), `UI/Loading` (bản pixel) |
| Emoji và ký tự lạ trong chữ | `UI/Glyphs` (bảng `ID`: emoji → hình trong `UI/Icons`); chữ trên biển trong thế giới không dùng emoji, dùng tham số `icon` của `Build.label` |
| Bản đồ nhỏ, nút về checkpoint (phím K) | `UI/Minimap`; chọn cổng ở `Checkpoints.nearest`; vị trí trong `UI/Hud`. Offset của UDim2 chỉ giữ số nguyên, nên toạ độ lẻ trên bản đồ ghi bằng Scale |
| Giờ boss hồi, thời tiết gọi boss | `BossRespawn` trong `Config/Game`; `Config/Weather` (đảo nào, bao lâu một đợt); `Services/WeatherService`; trạng thái là attribute `Weather_<đảo>`, `Boss_<id>` trên ReplicatedStorage |
| Hình bão; tiêu đề khu boss, bảng giờ, thẻ báo | `Controllers/Storms`; `UI/Lairs` |
| Chiêu riêng của 6 boss vùng: số liệu, tay sai, lúc nổi giận dưới nửa máu | `Config/BossSkills` (Damage = số lần đòn thường của boss, Cap = phần máu tối đa một đòn được lấy); cách ra đòn ở `Services/BossKits`; chọn chiêu, chấm trúng ở `Services/BossService`; vắng người thì về chỗ sau `Idle` giây, giữ máu `Keep` giây rồi mới hồi (`step` trong `Services/EnemyService`) |
| Hình báo đòn, cảnh chiêu boss | hình học chung hai phía ở `Shared/Hazard`; vẽ báo đòn ở `Controllers/Telegraphs`; cảnh và dáng boss ở `Controllers/BossFx` |
| Hỏi "chỗ này sắp trúng đòn không, né đi đâu" | `Controllers/Danger`: `Danger.at(position)`, `Danger.safe(position)`, `Danger.hop(position)` (nhảy qua sóng) |
| Màn boss ra mắt có máy quay khi bước vào sân | luật diễn ở `doorStep` trong `Services/BossService` (chỉ khi boss đầy máu và chưa ai đánh; đang đánh dở thì vào thẳng); cảnh từng boss ở `Stages` trong `Controllers/BossScene`; tên boss, bấm bỏ qua ở `UI/BossTitle` |
| Pet, trứng, vũ khí, trang bị, vật phẩm | `src/shared/Config/Pets`, `Weapons`, `Gear`, `Items` |
| Dungeon, Raid, Tower: số phòng, số mạng, thời gian, độ khó, máu trùm, bẫy, chiêu raid | `dungeon`, `raid`, `tower` trong `Config/Modes`; độ trâu của mọi quái theo cấp là `toughness` ở `Formulas` (đã nằm trong `enemyHp`), sát thương ở `enemyDamage`; xem bảng số đòn để hạ mỗi con: `cd tools/sim && ../bin/lune run balance.luau <nhân vật>`; luật chơi ở `src/server/Modes` |
| Trùm raid | `Config/Raids` |
| Đồ rơi và tỉ lệ của Dungeon, Raid, Tower (máy chủ và bảng Possible drops đọc chung) | `Config/Spoils`; trao đồ ở `src/server/Modes/Rewards` |
| Bộ trang bị riêng của ba chế độ; vũ khí raid và tháp | `ModeSets` trong `Config/Gear`; các món có `Raid`, `Floor` trong `Config/Weapons` |
| Hình phòng dungeon, sân raid, tầng tháp | `src/server/World/Rooms`; cửa, rương, vùng nổ, bầu trời ở `Controllers/Rooms` và `SCENES` trong `Controllers/Ambience` |
| Cửa sổ Game Modes | `UI/Windows/Modes` |
| Checkpoint: vị trí cổng, tên | `Config/Checkpoints`; hình cổng ở `Models/GateModels` và `World/Gates`; `Services/CheckpointService`; bảng Portals ở `UI/Windows/Portal`, luật đi ở `UI/Travel`, màn dịch chuyển ở `UI/Warp` (bản pixel dùng `UI/Wipe`) |
| AUTO tránh vật cản, nhảy, dò đường ra, bơi vào bờ | `Controllers/Pilot` (nhìn, dò), `walk`, `watch`, `paddle`, `reroute` trong `Controllers/AutoFight`; thử: `"auto escape 0" "auto escape 1" "auto escape 2"` |
| Gacha, độ hiếm, nhiệm vụ, chế độ chơi | `src/shared/Config/Gacha`, `Rarities`, `Quests`, `Modes` |
| Quái, đảo, điểm khám phá | `src/shared/Config/Enemies`, `Zones`, `Explore`; hình đảo ở `src/shared/WorldMap` |
| Sự kiện, PvP, mã quà | `src/shared/Config/Events`, `Pvp`, `Social` |
| Công thức sát thương, giá, kinh nghiệm | `src/shared/Formulas` |
| Hình khối nhân vật, pet, vũ khí, icon | `src/shared/Models`. Bút vẽ ở `Pen` (`relief` tự làm hình phồng từ hình phẳng), khớp cử động ở `Rig` |
| Hình từng nhân vật; vải, tóc, cánh bay theo người | `Models/HeroModels` (bảng `Outfits`), màu và nét mặt ở `Look` trong `Config/Heroes`; cử động ở bảng `CLOTH` trong `Controllers/Motion` (khối trục có thuộc tính `Cloth`, `Rest`) |
| Hình từng vũ khí | `Models/Forge`: bảng `LOOK` ghép dáng (`FORMS`) với hoạ tiết (`MOTIF`) |
| Hình giáp, nhẫn, dây chuyền, cánh | `Models/Armory`; vật phẩm ở `ItemModels`; trứng ở `EggModels` |
| Hình từng quái, boss | thư mục `Models/Enemies` theo vùng; cử động ở `animate` trong `Controllers/EnemyRenderer` |
| Cây, đá; lều, đèn, quầy; trại | `World/Nature`; `World/Goods`; `World/Camp` |
| 3 lối đánh khởi đầu | trường `Path`, `Bars` trong `Config/Heroes`; `Services/StarterService`; màn chọn ở `UI/Starter` |
| Nâng cấp vũ khí: cấp tối đa, giá, sức mạnh mỗi cấp, mốc phát sáng | `MaxLevel, LevelBonus, CoinRate, CoreFrom, Glow` cuối `Config/Weapons`; vàng, Upgrade Stone, Boss Core: `weaponUpgradeCost`, `enhanceCost` ở `Formulas`; số quặng, gỗ, đá, đá quý theo loại đồ, độ hiếm, vùng, cấp: `Config/Upgrade` (trừ đồ ở `InventoryService.pay`); máy chủ ở `ShopService`; giao diện ở `UI/Windows/Gear` |
| Vũ khí và vật phẩm thưởng của nhiệm vụ | `Reward.Weapon`, `Reward.Items` trong `Config/Quests`; vũ khí đó phải có `Quest = true` trong `Config/Weapons` |
| Thành tựu | `Config/Achievements`; `Services/AchievementService`; thẻ Achievements ở `UI/Windows/Quests` |
| Thẻ báo boss, sự kiện, thành tựu; huy hiệu số | `UI/Alerts`, `UI/Dots`; giờ boss trở lại là attribute `Boss_<id>` trên ReplicatedStorage (0 = đang có mặt), đọc qua `UI/Bosses` |
| Bản thường hay bản pixel | `src/look/smooth.luau`, `src/look/pixel.luau`; chỗ dùng là `Look` và `SMOOTH` trong `UI/Kit`, `UI/Icons`, `UI/Loading`, `UI/Starter`, `UI/Windows/Map` |
| Icon giao diện của bản thường (vẽ bằng Frame) | `UI/Icons`; icon bản pixel ở `Models/IconModels` |
| Hàng thông báo ở mép trên: thứ tự, số tin cùng lúc | `UI/Toast` (`Toast.place`, `Toast.slide`, bảng `ORDER`) |
| Bảng QUEST, BOUNTY và chữ mô tả nhiệm vụ, phần thưởng | `UI/QuestPanel`; thẻ Story ở `UI/Windows/Quests`; thưởng săn ở `F.bountyReward` |
| Tầm xa gần của chiêu | `Range`, `Cast`, `Width`, `Radius` trong `Config/Skills` và `Config/Heroes`; cách ngắm từng kiểu chiêu ở `src/shared/Aim` |
| Lệnh admin trong chat; thêm admin | ai được dùng: bảng `Names` trong `Services/AdminService` (tên đăng nhập; chủ dự án chỉ định, chủ game không có tên thì cũng không dùng được); danh sách lệnh ở `Config/Admin`; thử: `"admin live"` |
| Bù độ trễ mạng khi chấm trúng vòng đỏ; số máu mất, chớp đỏ | `BossService.lag`, `resolve` trong `Services/BossService`; sự kiện `Hurt` ở `Controllers/Effects`; thử: `"hurt live"` |
| Ngắm chiêu: chuột, kéo nút, ngắm giúp vào quái | `Controllers/Combat`; vạch ngắm ở `Controllers/Reticle`; nút kéo ở `dragAim` trong `UI/Hud`; máy chủ kiểm tra ở `aimed` trong `CombatService` |
| Xoá hết dữ liệu người chơi | `DataStoreName`, `BoardStoreName` trong `Config/Game` (đổi tên là bắt đầu kho mới) |
| Màn quay thưởng, màn ra mắt nhân vật hiếm | `UI/Reveal` (quay, thẻ, dọn dẹp khi chết hay lỗi), `UI/Entrance` (màn chung cho Epic, pet, trang bị) |
| Phim ra mắt riêng của tướng Legendary, Mythic | Mỗi tướng một mục trong `UI/Legends` (`Length`, `Reveal` = giây lộ mặt, `Look` = màu và hoa văn bảng tên, `Cues` = tiếng, `Moments` = chớp, rung, `Play` = dựng cảnh, trả về hàm vẽ theo giây `t`); bộ dựng (sân khấu, máy quay, quầng, mây, hạt, tướng cử động, bảng tên, chạm và SKIP) ở `UI/Cinema`. Tướng hiếm mới: thêm một mục là có phim, chưa có thì dùng màn chung |
| Cảnh nhỏ người khác thấy khi có người quay trúng, hạt trên vũ khí, hạt quanh người AFK | `SCENES` trong `Controllers/Showcase` |
| Chế độ AFK | mức thưởng ở `Modes.Afk`; `Services/AfkService`; đảo ở `World/AfkRealm`; màn hình ở `UI/Afk` |
| Đồ rơi từ boss và tỉ lệ | `Config/Drops`; vũ khí riêng của boss là các món có `Boss` trong `Config/Weapons`; `Services/DropService`; cảnh đồ văng ra ở `Controllers/Loot` |
| Vị trí, hướng, hình ranh giới, đường mòn, trại, đấu trường của từng vùng | `X, Z, Angle, Coast, Trail, Camp, Arena` trong `src/shared/Config/Zones` |
| Đường nối các vùng, bến câu, hồ, ốc đảo, cảnh lẻ, đường viền thế giới | `LINKS`, `PIERS`, `Lakes`, `Isles`, `Outcrops`, `Border` trong `src/shared/WorldMap` |
| Độ cao, kiểu đất của đất hoang và núi viền; cây đá rải ngoài vùng | `wild`, `surface`, `cellHeight` trong `src/shared/WorldMap`; `buildWilds` (`WILDS`) trong `Services/WorldService` |
| Thú cưỡi: giá, tốc độ, cấp cần, độ cao yên | `src/shared/Config/Mounts`; hình khối ở `src/shared/Models/MountModels`. Dữ liệu người chơi vẫn dùng khoá cũ `Boats`, `Boat` và mã cũ (raft, skiff, sloop, longboat, phoenix), không đổi tên |
| Người bán thú cưỡi: tên, lời chào; cửa sổ mua | `Grooms` trong `Config/Folk`; `UI/Windows/Stable`; hình chuồng ở `World/Lakes` |
| Đất hoang: bầy quái, mini-boss, làng, trạm nghỉ, tháp canh, phế tích | số liệu, đồ rơi ở `Config/Wilds`; `Services/WildsService`; hình ở `World/Settlements`; chỗ đặt do `WorldService.wild` chọn |
| Thêm một vùng mới | `Config/Zones` (vị trí, cấp), rồi mọi bảng theo mã vùng: `Enemies`, `BossSkills`, `Markets`, `Craft`, `Gather`, `Folk`, `BossRespawn`, `Weather`; `LINKS`, `PIERS` trong `WorldMap`; sân boss ở `World/BossAreas`. Nhiệm vụ mới chỉ thêm ở **cuối** `Quests.Main` |
| Chiêu của quái thường | `Config/MobSkills`; máy chủ ở `Services/MobSkills` |
| Vàng từ quái, nhiệm vụ | `F.coinWorth`, `F.CoinShare` trong `Formulas` |
| Thẻ báo mở đảo mới | `UI/IslandCard` |
| Về đúng cổng khi rời chế độ | `remember`, `goBack` trong `Services/ModeService` |
| Hình mượt của bản thường | `Voxel.form` (cầu, ống, dốc), `Slope` (lấp bậc bằng khối dốc), `softFace` trong `HeroModels`; cây đá: `put`, `limb` đầu `World/Nature`. Mọi chỗ rẽ nhánh theo `Look.Pixel` |
| Mua, lên, xuống thú cưỡi (máy chủ) | `src/server/Services/MountService`; tốc độ và độ cao ở `mount`, `dismount` trong `Services/CharacterService` |
| Hình thú cưỡi, phím B, nút RIDE (máy người chơi) | `src/client/Controllers/Mounts` |
| AUTO tự khai thác | `src/client/Controllers/AutoGather`; bật bằng `Combat.setAuto(true, việc)`; yêu cầu gửi máy chủ là `GatherWork`, `GatherEnter` trong `Services/GatherService`; nút ở `UI/Windows/Gather` |
| Bến câu, chuồng, hải đăng, cảnh lẻ | `src/server/World/Lakes` |
| Cổng chào và đèn dọc đường nối vùng | `src/server/World/Gateways` |
| Nút DASH và vị trí các nút | `src/client/UI/Hud` (bảng `PHONE`, `TABLET`); quãng lướt, thời gian hồi ở `Controllers/Combat` |
| Mặt đất, hồ, công trình | `src/server/World` |
| Khu boss của từng đảo | `src/server/World/BossAreas`; vị trí và cỡ ở `Arena` trong `Config/Zones` |
| Nút AUTO: chọn quái, khoảng cách, né đòn, lúc nào rút ra hồi máu, đi nhận nhiệm vụ (`errand`, `visit`, `hunting`), lúc nào tung chiêu | `src/client/Controllers/AutoFight` (né đòn hỏi `Controllers/Danger`); đo thử: `lune run autobench.luau <nhân vật> <vùng> [giây] [boss]`; đường sang phòng kế tiếp ở `Rooms.next` trong `Controllers/Rooms` |
| Hình hiệu ứng chiêu | cảnh từng chiêu ở `Controllers/SkillFx`; khối có viền, sao, vòng, trụ ở `Controllers/Shapes`; màu theo hệ ở `Controllers/Themes`; trần số khối cùng lúc là 480 |
| Sông, hồ, thác, bờ sông | danh sách `Streams` trong `src/shared/WorldMap`; cầu gỗ và lau sậy ở `src/server/World/Rivers` |
| Cỏ, hoa, sỏi quanh người chơi | `src/client/Controllers/Foliage` (vẽ ở máy người chơi, không tính vào số khối) |
| Trời, nắng, sương, màu nước từng đảo | bảng `MOOD` trong `src/client/Controllers/Ambience` |
| Luật chơi phía máy chủ | `src/server/Services` |
| Hiệu ứng, animation, điều khiển | `src/client/Controllers` |
| Giao diện | `src/client/UI` |

## Quy tắc
- `src/server/Packages/ProfileStore` là thư viện lưu dữ liệu của bên ngoài, không sửa.
- Máy chủ quyết định mọi thứ: sát thương, tiền, rơi đồ, trao đổi. Client chỉ gửi yêu cầu và hiển thị.
- Không dùng ID asset bên ngoài; mọi hình dựng bằng khối trong code.
- Đảo được dựng khi game chạy, nên mở file trong Studio lúc chưa bấm Play chỉ thấy bầu trời.
- Không đổi tên khoá trong dữ liệu người chơi nếu không viết phần chuyển đổi, vì sẽ mất dữ liệu cũ.
- Số khối: trong tầm tải 1024 stud của một người chơi nên dưới 24.000 (cao nhất đang là 9.005); cả thế giới đang là khoảng 69.100, **vượt xa mức tự đặt** (mặt đất 27.668; tính cả các hầm mỏ; cây chặt được, đá, rương là khối vô hình do máy người chơi vẽ), nên dưới 45.000 (chưa tính thú cưỡi, do máy người chơi vẽ; mỗi phòng dungeon, raid, tháp đang mở thêm khoảng 230–590 khối). Đếm bằng `tools/sim/world_count.luau`. Hai mức này là tự đặt, chưa đo trên điện thoại thật.

## Lệnh (Linux; máy khác thì dùng Rojo của máy đó)
```bash
bash tools/setup.sh        # tải rojo, lune, luau-lsp (thêm "art" để dựng ảnh)
bash tools/build.sh        # kiểm tra kiểu + tạo build/SpiritBeastRealm.rbxl và build/SpiritBeastRealm-pixel.rbxl
bash tools/test.sh         # chạy bộ test trên bản vừa build
```
`tools/sim/engine.luau` là **bộ giả lập** Roblox. Test đạt không có nghĩa là chạy đúng trong Studio.
Sửa bố cục đảo xong thì xem sơ đồ nhìn từ trên và cảnh báo khoảng cách: `cd tools/sim && ../bin/lune run plan.luau && python3 plan.py so-do.png`, rồi chạy `bash tools/test.sh world_check`.
Test bản pixel: `RBXL=$PWD/build/SpiritBeastRealm-pixel.rbxl bash tools/test.sh`. Test riêng phần ngắm: `bash tools/test.sh "aim live" "aim live phone"`; nút AUTO: `"auto field" "auto quest" "auto dungeon"`; những thứ mới của bản 14: `"v14 live" "v14 phone" mobs "auto focus" "auto travel"`; những thứ mới của bản 13: `v13 "v13 phone"` (ảnh: nhóm `v13` của `dump.luau`; người câu cá: `bash tools/world/go.sh angler`); khu boss: `lair_check`; chiêu và màn ra mắt của boss: `"bosses live" "bosses deferred"` (khoảng 7 phút mỗi bản, thêm `ONLY=dragon LOUD=1` để thử một con); hiệu ứng chiêu: `c_fx` (chậm, khoảng 4 phút).
Đo AUTO đánh được bao nhiêu: `cd tools/sim && RBXL=<file build> ../bin/lune run autobench.luau <nhân vật> <vùng> [giây] [boss]`. Xem hình chiêu và vạch ngắm: `../bin/lune run fxshot.luau skills novice` hoặc `aim`, rồi `cd ../view && node fx.mjs data/<file>.json out/x.png 4`.
Test riêng khu chợ và Travelling Market: `"market live"`; nâng cấp chiêu: `"skills live" "skills fx"`; tạo nhân vật lúc vào game: `"character live"`; quặng và chế đồ: `"craft live" "craft live ui"` (ảnh: nhóm `craft`); chặt cây, hầm mỏ, câu cá, rương: `"gather live" "gather ui"` (ảnh: nhóm `gather` của `dump.luau`; ảnh thế giới: `tools/world/gather.luau` rồi `node scene.mjs gather`); cấp riêng và đổi nhân vật: `"herolevel live"` (ảnh: nhóm `hero` của `dump.luau`); bản đồ nhỏ: `minimap "minimap phone"`; chỉ đường: `router guide`; thời tiết và boss: `"weather live"`; nhiệm vụ và NPC: `quests`. Chạy cả bộ mất hơn 20 phút, nên chạy nền.
Đo thời gian và độ khó của ba chế độ với người chơi đúng cấp: `cd tools/sim && ../bin/lune run roompace.luau raid 1 2` (chế độ, số người, vùng/raid/cấp; cần `RBXL=` trỏ tới file build).
Xem kỹ hình một nhóm: `cd tools/sim && ../bin/lune run art.luau models`, rồi `cd ../art && node shot.mjs "zoom~weapon2~all~8~-28~11:1700x900:o=ten"` (nhóm: weapon2 held gear item2 hero enemy pet; số thứ hai là góc xoay). Đồ trong thế giới: `bash tools/world/props.sh`.
Ảnh boss trong sân thật: `cd tools/world && RBXL=<file build> ../bin/lune run scene.luau enter volcano` (tên đảo; hoặc `skill volcano`, một chiêu: `ONLY=breath TIMES=1,2`, `rise`, `leave`, `storm`) rồi `node scene.mjs enter` (cần `data/world.json` do `go.sh` tạo). Dựng ảnh (cần Playwright): `bash tools/world/go.sh afk` cho đảo AFK; `cd tools/sim && ../bin/lune run dump.luau grow 1280 720 "" 1` (và `2`) rồi `cd ../view && node shot.mjs grow_weapon,bg.png grow_bosses,bg.png grow_reveal7,bg.png` cho giao diện đợt nâng cấp; phòng dungeon, raid, tháp: `cd tools/world && ../bin/lune run rooms.luau && DATA=data/rooms.json node shot.mjs rooms raids`, giao diện của chúng là nhóm `room` của `dump.luau`, hiệu ứng là `fxshot.luau rooms`; cổng: `bash tools/world/go.sh portal` và nhóm `portal`; `bash tools/world/go.sh wide hub2 night docks boats joins` cho ảnh vùng, bến và thú cưỡi (góc máy trong `eyes.mjs` còn đặt theo bản đồ cũ, chưa chỉnh); `cd tools/sim && ../bin/lune run dump.luau mount 1280 720` rồi `cd ../view && node shot.mjs mount_near mount_ride mount_map mount_shop` cho giao diện thú cưỡi; ảnh quảng bá thì `cd tools/sim && ../bin/lune run art.luau models && ../bin/lune run art.luau all hub meadow volcano crystal`, rồi `cd ../art && node shot.mjs thumb_main:r=2`.
Test riêng thú cưỡi: `bash tools/test.sh "mounts live"`; đất hoang: `wilds "wilds client"`; dẫn đường toàn bản đồ chia 3 phần: `"world_check 1 3" "world_check 2 3" "world_check 3 3"`; AUTO khai thác: `"auto gather"`; phần nâng cấp, thành tựu, thẻ báo, màn ra mắt, AFK: `bash tools/test.sh "growth live"`; phim ra mắt riêng và mọi lối thoát của nó: `reveal "reveal phone"`; checkpoint: `"gates live"`; dungeon, raid, tháp và cửa sổ của chúng: `bash tools/test.sh "rooms dungeon" "rooms raid" "rooms tower" "rooms ui"`.
Đo thời gian và độ khó của ba chế độ với người chơi đúng cấp: `cd tools/sim && ../bin/lune run roompace.luau raid 1 2` (chế độ, số người, vùng/raid/cấp; cần `RBXL=` trỏ tới file build).
Xem kỹ hình một nhóm: `cd tools/sim && ../bin/lune run art.luau models`, rồi `cd ../art && node shot.mjs "zoom~weapon2~all~8~-28~11:1700x900:o=ten"` (nhóm: weapon2 held gear item2 hero enemy pet; số thứ hai là góc xoay). Đồ trong thế giới: `bash tools/world/props.sh`.
Ảnh phim ra mắt: `cd tools/sim && CINE=saint AT="0.5 2.1 3.4" ../bin/lune run dump.luau cine 1280 720` (bỏ `CINE`, `AT` thì chụp cả 5 tướng ở các mốc mặc định; điện thoại: `844 390 _phone`) rồi `cd ../view && node shot.mjs cine_saint1,bg.png`; chấm đỏ chỉ đường: nhóm `track`; cảnh nhỏ ngoài thế giới: `fxshot.luau show voidking dragoon saint assassin voidking emperor`. Dựng ảnh (cần Playwright): `bash tools/world/go.sh afk` cho đảo AFK; `cd tools/sim && ../bin/lune run dump.luau grow 1280 720 "" 1` (và `2`) rồi `cd ../view && node shot.mjs grow_weapon,bg.png grow_bosses,bg.png grow_reveal7,bg.png` cho giao diện đợt nâng cấp; phòng dungeon, raid, tháp: `cd tools/world && ../bin/lune run rooms.luau && DATA=data/rooms.json node shot.mjs rooms raids`, giao diện của chúng là nhóm `room` của `dump.luau`, hiệu ứng là `fxshot.luau rooms`; cổng: `bash tools/world/go.sh portal` và nhóm `portal`; `bash tools/world/go.sh wide hub2 night docks boats joins` cho ảnh vùng, bến và thú cưỡi (góc máy trong `eyes.mjs` còn đặt theo bản đồ cũ, chưa chỉnh); `cd tools/sim && ../bin/lune run dump.luau mount 1280 720` rồi `cd ../view && node shot.mjs mount_near mount_ride mount_map mount_shop` cho giao diện thú cưỡi; ảnh quảng bá thì `cd tools/sim && ../bin/lune run art.luau models && ../bin/lune run art.luau all hub meadow volcano crystal`, rồi `cd ../art && node shot.mjs thumb_main:r=2`.

## Git
Kho: https://github.com/MDuc2007/spirit-beast-realm (remote `origin`, nhánh `main`). Mỗi bản đăng Roblox: commit, đẩy lên, và thêm một mục ở đầu "Nhật ký cập nhật" trong `README.md`. Không đưa lên: `docs/nhat-ky-phien.md` (lời trao đổi riêng), file zip, công cụ tải về. Đẩy lên git không làm game trên Roblox đổi.

## Cập nhật game đã đăng
Đăng tự động: `bash tools/publish.sh 131162456596098 build/SpiritBeastRealm.rbxl` (bản thường, đang dùng; bản pixel là `build/SpiritBeastRealm-pixel.rbxl`) (Open Cloud, ghi đè bản đang chạy). Khoá API nằm trong Network secrets của môi trường cloud, gửi tới `apis.roblox.com` bằng header `x-api-key`; không ghi khoá vào file. Chỉ đăng khi chủ dự án bảo, và sau khi build + test xong. Bản cũ khôi phục được trong lịch sử phiên bản của place.

Đăng bằng tay: Mở file `.rbxl` mới trong Studio → **Tệp → Đăng dưới dạng** → Spirit Beast Realm → place hiện tại → **Ghi đè**.
Nếu chủ dự án đã tự sửa trong Studio thì phải lấy lại file của họ trước, nếu không phần đó sẽ mất.
