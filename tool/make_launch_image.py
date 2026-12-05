"""Writes the launch screen art from the Mochi app icon, scaled only.

- iOS: the launch screen (ios/Runner/Base.lproj/LaunchScreen.storyboard)
  centres a 200 pt LaunchImage, so app_icon.png is scaled to 200, 400 and
  600 px as LaunchImage.png, LaunchImage@2x.png and LaunchImage@3x.png.
- Android 12+: the system splash draws windowSplashScreenAnimatedIcon (no icon
  background) in a 288 dp box. The launcher's foreground mipmaps are sized for
  a 108 dp layer and look soft scaled up there, so app_icon_foreground.png is
  scaled to 1152 px (288 dp at xxxhdpi) as drawable-nodpi/splash_mochi.png.
- Android 11 and older: launch_background.xml needs a bitmap (on 8 to 11
  @mipmap/ic_launcher is the adaptive icon XML, which a <bitmap> cannot draw),
  so app_icon.png is scaled to 640 px (160 dp at xxxhdpi) as
  drawable-xxxhdpi/launch_mochi.png.

The art is never redrawn.

Run from the repo root: python3 tool/make_launch_image.py
Needs Pillow.
"""
import argparse
import os

from PIL import Image

ART = 'assets/art/app_icon'
IOS_DIR = 'ios/Runner/Assets.xcassets/LaunchImage.imageset'
ANDROID_SPLASH = 'android/app/src/main/res/drawable-nodpi/splash_mochi.png'
ANDROID_LAUNCH = 'android/app/src/main/res/drawable-xxxhdpi/launch_mochi.png'
IOS_POINTS = 200
ANDROID_SPLASH_PX = 1152
ANDROID_LAUNCH_PX = 640


def scale(src, size, dest):
    art = Image.open(src).convert('RGBA')
    art.resize((size, size), Image.LANCZOS).save(dest, optimize=True)


def main(root):
    icon = os.path.join(root, ART, 'app_icon.png')
    for factor, name in ((1, 'LaunchImage.png'), (2, 'LaunchImage@2x.png'), (3, 'LaunchImage@3x.png')):
        scale(icon, IOS_POINTS * factor, os.path.join(root, IOS_DIR, name))
    splash = os.path.join(root, ANDROID_SPLASH)
    os.makedirs(os.path.dirname(splash), exist_ok=True)
    scale(os.path.join(root, ART, 'app_icon_foreground.png'), ANDROID_SPLASH_PX, splash)
    scale(icon, ANDROID_LAUNCH_PX, os.path.join(root, ANDROID_LAUNCH))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--root', default='.', help='the repo root (default: the current folder)')
    main(parser.parse_args().root)
