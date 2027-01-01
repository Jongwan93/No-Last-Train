"""같은 가구의 다른 모습들(goods_props.gd)을 own.png의 아래에 이어 붙여요. 다시 돌리면 전에 붙인 것을 떼고 새로 붙여요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> goods
  python tools/art/goods.py <폴더> assets/art
이름: f_sofa_2/0 처럼 가구, 모습 번호, 방향 (wares.gd)"""
import glob, re, sys
from multiprocessing import Pool
import homes
from shrink import prop

if __name__ == "__main__":
    shots, out = sys.argv[1:3]
    things = {}
    with Pool(6) as pool:
        for one in pool.imap_unordered(prop, sorted(glob.glob(shots + "/f_*.png"))):
            things.update(one)
    homes.join(things, out, lambda k: re.match(r"f_[a-z]+_\d+/", k))
