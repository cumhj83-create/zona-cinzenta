import os, numpy as np
from PIL import Image

os.makedirs('tex', exist_ok=True)
rng = np.random.default_rng(3)
S = 2048

materiais = dict(
    ground=(78, 74, 48), concrete=(135, 132, 124), bark=(75, 55, 40),
    leaf=(45, 68, 38), metal=(70, 72, 76), wood=(130, 82, 45), cloth=(70, 80, 62),
)

for nome, cor in materiais.items():
    h = sum(
        np.asarray(Image.fromarray((rng.random((s, s)) * 255).astype('uint8')).resize((S, S), 3), float) * w
        for s, w in ((8, .35), (32, .25), (128, .2), (512, .12), (2048, .08))
    ) / 255
    if nome in ('bark', 'wood'):
        h = h * .5 + .25 * (1 + np.sin(np.linspace(0, 500, S) + h * 25)) * .5
    if nome == 'concrete':
        h[::256] *= .5
        h[:, ::256] *= .5
    cor_img = np.clip(np.array(cor) * (.35 + 1.3 * h[..., None]), 0, 255).astype('uint8')
    Image.fromarray(cor_img).save(f'tex/{nome}.png')

    dy, dx = np.gradient(h * 12)
    v = np.dstack((-dx, dy, np.ones_like(h)))
    v /= np.linalg.norm(v, axis=2, keepdims=True)
    Image.fromarray(((v + 1) * 127.5).astype('uint8')).save(f'tex/{nome}_n.png')

print('texturas geradas em tex/')
