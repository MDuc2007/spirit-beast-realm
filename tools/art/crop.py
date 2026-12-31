from PIL import Image; import glob
for f in glob.glob('out/cap_*.png')+['out/logo.png']:
    im=Image.open(f); b=im.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox(); im.crop(b).save('caps/'+f.split('/')[1].replace('cap_','')); print(f,b)
