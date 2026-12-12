"""Image-level regressions for the chapter visual-polish bake."""
import unittest
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

SOURCE = Path(__file__).resolve().parent
CONTENT = SOURCE.parents[1] / 'godot' / 'content'


class VisualPolishTests(unittest.TestCase):
    def test_broadcast_uses_the_accepted_cabinet_console_cg(self):
        master = SOURCE / 'broadcast-cabinet-master.png'
        runtime = CONTENT / 'cg-broadcast-seal.png'
        self.assertEqual(master.read_bytes(), runtime.read_bytes(),
                         'The runtime CG must use the reviewed cabinet-console master')
        with Image.open(runtime) as picture:
            self.assertEqual(picture.size, (1672, 941))

    def test_paving_keeps_the_user_restored_original(self):
        name = 'village-lower-cobbles-64.png'
        self.assertTrue((SOURCE / ('before-' + name)).read_bytes() == (CONTENT / name).read_bytes(),
                        'The withdrawn paving experiment must not replace the original runtime PNG')

    def test_workshop_window_reads_as_night_without_repainting_people(self):
        name = 'cg-nagi-saya-mio-lantern-workshop.png'
        before = Image.open(SOURCE / ('before-' + name)).convert('RGB')
        after = Image.open(CONTENT / name).convert('RGB')
        self.assertEqual(before.size, after.size)
        glass = (12, 12, 220, 80)
        old_light = ImageStat.Stat(before.crop(glass).convert('L')).mean[0]
        new_light = ImageStat.Stat(after.crop(glass).convert('L')).mean[0]
        self.assertLess(new_light, old_light * .84, 'Rain-window glass should lose its daylight-bright read')
        for box in [(260, 195, 600, 750), (790, 35, 1190, 750), (1200, 80, 1672, 820), (0, 420, 1672, 941)]:
            self.assertIsNone(ImageChops.difference(before.crop(box), after.crop(box)).getbbox(),
                              'Faces, hands, costumes and table must stay pixel-identical')


if __name__ == '__main__':
    unittest.main()
