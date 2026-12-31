cd "$(dirname "$0")"; Z=${1:-960x540}
(timeout 100 node shot.mjs icon:512x512 thumb_main:$Z thumb_boss:$Z thumb_islands:$Z & timeout 100 node shot.mjs thumb_pets:$Z thumb_heroes:$Z background:$Z thumb_pvp:$Z; wait)
python3 -c "
from PIL import Image
im=[Image.open(f'out/{n}.png').convert('RGB') for n in ['thumb_main','thumb_boss','thumb_pets','thumb_heroes','background','thumb_islands','thumb_pvp']]
W=Image.new('RGB',(1600,1800),'white')
for i,x in enumerate(im): W.paste(x.resize((800,450)),((i%2)*800,(i//2)*450))
W.paste(Image.open('out/icon.png').convert('RGB').resize((450,450)),(800,1350)); W.save('out/sheet.png')"
