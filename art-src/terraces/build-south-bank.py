"""Rebuild the south bank atlas from the village's stone and ground material masters."""

from pathlib import Path

import numpy as np
from PIL import Image


ART = Path(__file__).resolve().parent
CONTENT = ART.parents[1] / "godot" / "content"
SCALE = 2  # 64 atlas pixels per 32 px world tile
LEFT, NORTH = 128, 736
WIDTH, HEIGHT = 896, 352


def read_material(path, size, box=None):
    with Image.open(path) as source:
        image = source.convert("RGB")
        if box:
            image = image.crop(box)
        return np.asarray(image.resize(tuple(n * SCALE for n in size), Image.Resampling.LANCZOS))


def mirrored(coord, length):
    index = np.floor(coord * SCALE).astype(int) % (length * 2)
    return np.minimum(index, length * 2 - 1 - index)


def sample(material, u, v):
    return material[mirrored(v, material.shape[0]), mirrored(u, material.shape[1])]


def saturate(value):
    return np.clip(value, 0, 1)


def mix(a, b, amount):
    return a + (b.astype(np.float32) - a) * np.asarray(amount)[..., None]


def tinted(rgb, factor):
    return rgb * np.asarray(factor)[..., None]


def rgba(rgb, alpha):
    result = np.empty((HEIGHT * SCALE, WIDTH * SCALE, 4), dtype=np.uint8)
    result[:, :, :3] = np.uint8(np.clip(rgb, 0, 255))
    result[:, :, 3] = np.uint8(255 * saturate(alpha))
    return Image.fromarray(result)


def contour(x, vertices):
    xs, ys = zip(*vertices)
    return np.interp(x, xs, ys)


def build():
    x = LEFT + (np.arange(WIDTH * SCALE)[None, :] + .5) / SCALE
    y = NORTH + (np.arange(HEIGHT * SCALE)[:, None] + .5) / SCALE
    bank = read_material(ART / "south-bank-stone.png", (254, 142))
    blocks = read_material(ART / "south-alley-wall.png", (388, 35), (50, 269, 2110, 480))
    coping = read_material(ART / "south-alley-wall.png", (417, 8), (50, 269, 2110, 309))
    field = read_material(ART / "south-alley-paving.png", (386, 104))
    earth = read_material(CONTENT / "village-woodland-floor-64.png", (480, 252), (96, 173, 1056, 677))
    # The interior of a single slab has no cross-joint. Each tread can then be
    # dressed with its own staggered stone ends without a spurious second riser.
    slab = read_material(ART / "south-alley-paving.png", (66, 17), (720, 9, 935, 90))
    ledge = contour(x, [(128,821),(195,808),(235,803),(357,803),(385,791),(505,791),
                        (525,785),(575,785),(672,785),(745,785),(764,792),(885,792),(1024,810)])
    front = contour(x, [(128,948),(209,964),(270,968),(316,983),(386,984),(437,1004),
                        (506,1005),(549,1022),(582,1027),(768,1027),(901,975),(1024,942)])
    shore = contour(y, [(736,1002),(790,988),(815,968),(851,906),(880,851),
                        (913,798),(928,768),(1057,768),(1088,763)])
    rise = saturate((y-800)/128)
    level = np.floor(8*rise)/8
    depth = (1-level)*34
    # The top rims have parallel axes. Each tread buries a little more of the
    # two wall faces, exposing a wider run of stone as the path reaches daylight.
    left_lip = 549.5 + 15*rise
    right_lip = 698.5 - 15*rise
    inner = np.minimum(x-left_lip, right_lip-x)
    toe = inner-depth
    notch = toe >= 0
    patina = 2.2*np.sin(x*.089+y*.111) + 1.3*np.sin(x*.39-y*.26)
    west_fade = saturate((x-139+4*np.sin(y*.044))/37)
    shelf_end = saturate((shore-x)/1.6) * west_fade
    # The high shelf is one continuous body. Only its exposed perimeter has
    # coping; a long, south-facing foundation continues beneath the bridgehead.
    body = Image.new("RGBA", (WIDTH*SCALE, HEIGHT*SCALE))
    foot_shadow = .47*saturate((front+45-y)/13)*saturate((y-front)/4)
    rear_shadow = .48*saturate((y-ledge+12)/11)*saturate(ledge+1-y)
    rear_shadow = rear_shadow * ~notch
    ink = np.array([25, 31, 27])
    body.alpha_composite(rgba(ink, (foot_shadow+rear_shadow)*shelf_end))
    course = y-front
    face = sample(blocks, x-120, course)
    face = tinted(face, .93-.27*saturate(course/33))
    base = saturate((38+patina*.56-course)/3)*saturate(course+1)
    body.alpha_composite(rgba(face, base*shelf_end))
    # The eastern bank recedes with the creek. Its outward face continues
    # below the crest, leaving the timber deck set into the west abutment.
    waterfront = contour(x, [(768,928),(798,913),(851,880),(906,851),(968,815),(988,790),(1002,736)])
    water_course = y-waterfront
    return_wall = (x>767)*(x<993)*(water_course>0)*(water_course<32)*(y<928)*(y>=ledge)
    return_face = sample(blocks, x*1.11-18, water_course)
    body.alpha_composite(rgba(tinted(return_face,.74-.16*saturate(water_course/32)),
                              return_wall*saturate((32-water_course+patina*.4)/2)))

    # Earth can grow back over the masonry; weathered stones remain visible at
    # the brow, round the cut and under the vegetation on both shoulders.
    roughness = np.sin(x*.012+y*.019)*.12 + np.cos(x*.037-y*.018)*.09
    moss = saturate(.47 + roughness
                    - .31*np.exp(-abs(y-ledge)/21) - .21*np.exp(-abs(y-front)/22)
                    - .23*np.exp(-np.minimum(abs(x-576),abs(x-672))/39))
    rock = sample(bank, x-125 + 1.8*np.sin(y*.014), y+6*np.sin(x*.012))
    top = mix(rock * np.array([.80,.85,.88]), sample(earth,x+71,y-402), moss)
    cap_color = sample(coping,x-108,y-ledge)
    top = mix(top,cap_color,saturate((8+patina*.37-(y-ledge))/2))
    top = mix(top,sample(coping,x+38,y-front+6),
              saturate((y-front+5+patina*.32)/2)*.82)
    shelf = saturate((y-ledge)*1.5)*saturate((front-y)*2)*shelf_end
    # Beyond the shoulder the original creek meets the irregular edge.
    stone_top = rgba(top,shelf)
    body.alpha_composite(stone_top)

    # In the notch, the upper inner faces disappear as the walking surface
    # catches up with the coping. Their receding outline is the height ruler.
    inside = (inner > 0) & (y < 930)
    side = sample(blocks, y-691, 2+inner)
    side = tinted(side, np.where(x<624,.89,.72) * (1-.19*saturate(inner/20)))
    body.alpha_composite(rgba(side, inside*(toe<0)*saturate(y-ledge)))
    rim = sample(coping, y-774, -inner)
    body.alpha_composite(rgba(rim, (inner<=0)*saturate((8+inner)/1.4)
                              *saturate(y-ledge)*saturate((927-y)/21)))

    # The low alley's dressed stone continues into a short apron. The top
    # flight opens out onto the same bed of flagstones as the bridge abutment.
    low = sample(field,x-128,y-672+29)
    low = low * np.array([.83,.83,.81]) + 2
    old = Image.open(CONTENT / "village-south-landing-64.png").convert("RGBA")
    # Reuse the actual last alley course to avoid a grout seam at the join.
    low_row = np.asarray(old)[-1, ((x-128)*SCALE).astype(int).clip(0,old.width-1)[0], :3]
    low = mix(low, low_row, saturate((806-y)/6))
    # A staggered continuation of the smaller village pavers wraps the bend.
    # Keep its last course square to the timber deck.
    high = sample(field,x*1.23-375,y*1.19-881)
    high = high * np.array([.86,.86,.84]) + 2
    # Gentle, widening turn inside the high ground, with a single continuous
    # threshold against the wooden deck. Chip the free edges of the paving.
    left_edge = contour(y,[(736,562),(904,562),(935,565),(952,566),(986,572),(1027,589)])
    upper_edge = contour(x,[(128,929),(675,910),(684,916),(693,924),(705,929),(725,932),(747,930),(768,928)])
    path_left = saturate((x-left_edge+patina)/4)
    path_right = saturate((y-upper_edge+patina*.9)/4) * (x<768)
    road = path_left * np.maximum(notch, path_right)*saturate((front-y)/2.5)
    road *= ((y>=800) & (x>=left_edge-4))
    # The side of the passage must show the original alley underneath the cut
    # in front of the first tread, including the recessed corners at the mouth.
    mouth = saturate(toe+1)*saturate((809-y)/2)*saturate((y-799)/1.5)
    body.alpha_composite(rgba(low,mouth))
    road *= saturate((y-806)/5)
    surface = mix(low,high,saturate((y-907)/18))
    # The worn line of foot traffic rounds the bend. Moss gathers in the
    # joints in the quieter corners, continuing the adjoining hillside.
    bend = abs(np.hypot(x-661,y-945)-37)
    travel = np.where(x>661, abs(y-982), np.where(y>945,bend,abs(x-624)))
    verge = saturate((travel-34+patina)/17)*saturate((y-917)/12)
    surface = mix(surface,top,verge*.28)
    surface = tinted(surface, 1+.063*np.exp(-((travel/21)**2))*saturate((y-917)/12))

    # Eight 20 px runs rise by 4 px each. From the south-facing camera the
    # north-facing risers are hidden by their noses. Cast the lip's shadow
    # back onto the lower tread, then light the edge of the next stone.
    row = np.floor((y-804)/16).astype(int).clip(0,7)
    joints = np.array([35,60,46,30,64,41,57,36])[row]
    u = x-576
    v = y-(804+16*row)
    worn = np.sin(x*.25+row*2.6)*.38 + np.sin(x*.119+row*.9)*.52
    stone_end = u>joints
    course_top = sample(slab,u+row*11+stone_end*26,v+row*3)
    exposure = (.74+.22*rise) * (1.0 - .22*np.exp(-np.maximum(toe,0)/(2+depth*.68)))
    tread = tinted(course_top,exposure*(.99+.034*stone_end)) * np.array([1.06,1.015,.96])
    joint = abs(u-joints-.45*np.sin(v*.34+row))
    tread = tinted(tread, 1-.32*saturate((1.3-joint)/.9))
    tread = tinted(tread, 1-.36*saturate((v+worn-13.1)/2))
    tread = tinted(tread, 1+.24*saturate((1.5-abs(v+worn-.8))/1.5))
    has_tread = notch*(y>=804)*(y<929)
    surface = mix(surface,tread,has_tread*saturate((929-y)/12))
    body.alpha_composite(rgba(surface,road))

    # Bearing stones sit under both wooden rails. Normal street pavers meet
    # the plank ends between them, without a threshold across the walk.
    for rail_y in (928,1009):
        bearing = (x>=754)*(x<771)*(y>=rail_y)*(y<rail_y+14)
        bearing_top = sample(coping, x+36, (y-rail_y)*.66)
        bearing_face = sample(blocks, x+17, 6+(y-rail_y-9)*2.2)
        body.alpha_composite(rgba(mix(bearing_top,bearing_face,saturate(y-rail_y-9)),bearing))

    # Remove any shelf material across the entrance above the first tread.
    # This exposes the existing low street right up to the first stone.
    pixels = np.array(body)
    pixels[:, :, 3] = np.where(notch & (y<800),0,pixels[:, :, 3])
    body = Image.fromarray(pixels)
    # Only the solid lip overlaps actors on row 24. Never paint the ground's
    # cast shadow or the mouth into the foreground layer.
    solid = shelf * (inner < .2) * (y<800)
    rim_row = rgba(np.asarray(body)[:,:,:3],solid).crop((0,32*SCALE,WIDTH*SCALE,64*SCALE))
    atlas = Image.new("RGBA",(WIDTH*SCALE,(HEIGHT+32)*SCALE))
    atlas.paste(body)
    atlas.paste(rim_row,(0,HEIGHT*SCALE))
    atlas.save(CONTENT / "village-south-rise-64.png",optimize=True)


if __name__ == "__main__":
    build()
