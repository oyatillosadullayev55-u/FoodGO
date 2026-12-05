"""apps/<ilova> papkalarini tool/apps.json bo'yicha sozlaydi.

`flutter create` bilan yaratilgan loyihaga OsonGo nomi, Android ID, imzo,
ruxsatlar, kirish nuqtasi va veb sahifasini yozadi. Qayta ishga tushirsa
bo'ladi. Ishga tushirish (repo ildizidan):
    python tool/setup_apps.py
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def write(path, text):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def read(path):
    with open(os.path.join(ROOT, path), encoding='utf-8') as f:
        return f.read()


PUBSPEC = """name: osongo_{key}
description: "{about}"
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ^3.13.4

resolution: workspace

dependencies:
  flutter:
    sdk: flutter
  osongo_core:
    path: ../../packages/osongo_core

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
"""

MAIN = """import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_{key}.dart';

/// "{name}": {about_lower}
Future<void> main() => bootstrap(
  flavor: AppFlavor.{key},
  routes: {key}Routes(),
);
"""

TEST = """import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_{key}.dart';

void main() {{
  test("ilova o'z nomi va yo'llari bilan yig'iladi", () {{
    expect(AppFlavor.{key}.appName, '{name}');
    // Kirish sahifalari va ilovaning o'z paneli.
    expect({key}Routes().length, greaterThan(4));
  }});
}}
"""
SIGNING = '''// Imzo kaliti barcha ilovalar uchun bitta: repo ildizidagi key.properties
// (gitga kirmaydi). Bo'lmasa debug kalit ishlatiladi.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("../../../key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {'''

LOCATION = """    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
"""


def gradle(key, app):
    path = f'apps/{key}/android/app/build.gradle.kts'
    s = read(path)
    if 'keystoreProperties' not in s:
        s = 'import java.util.Properties\nimport java.io.FileInputStream\n\n' + s
        s = s.replace('android {', SIGNING, 1)
        s = s.replace(
            'targetCompatibility = JavaVersion.VERSION_17\n',
            'targetCompatibility = JavaVersion.VERSION_17\n'
            '        // flutter_local_notifications uchun kerak.\n'
            '        isCoreLibraryDesugaringEnabled = true\n', 1)
        s = s.replace(
            '    buildTypes {',
            '''    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = rootProject.file("../../../" + keystoreProperties["storeFile"])
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    // Native kutubxonalar (Flutter dvigateli va dastur kodi) APK ichida
    // siqilgan holda turadi: yuklab olinadigan fayl ~2 baravar kichik.
    // O'rnatilganda Android ularni bir marta ochib qo'yadi.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    buildTypes {''', 1)
        s = s.replace(
            'signingConfig = signingConfigs.getByName("debug")',
            'signingConfig = signingConfigs.getByName(\n'
            '                if (keystorePropertiesFile.exists()) "release" else "debug"\n'
            '            )', 1)
        s = s.rstrip('\n') + '\n\ndependencies {\n' \
            '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'
    s = re.sub(r'\s*// TODO: Specify your own unique Application ID[^\n]*\n', '\n', s)
    s = re.sub(r'applicationId = "[^"]+"', f'applicationId = "{app["id"]}"', s)
    write(path, s)


def manifest(key, app):
    path = f'apps/{key}/android/app/src/main/AndroidManifest.xml'
    s = read(path)
    s = re.sub(r'android:label="[^"]*"', f'android:label="{app["name"]}"', s)
    if app['location'] and 'ACCESS_FINE_LOCATION' not in s:
        s = s.replace('\n    <application', '\n' + LOCATION + '    <application', 1)
    write(path, s)


def web(key, app):
    top, bottom = app['colors']
    write(f'apps/{key}/web/index.html', f"""<!DOCTYPE html>
<html lang="uz">
<head>
  <base href="$FLUTTER_BASE_HREF">
  <meta charset="UTF-8">
  <meta content="IE=Edge" http-equiv="X-UA-Compatible">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="{app['name']} — {app['about']}">
  <meta name="theme-color" content="{top}">
  <meta name="mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-status-bar-style" content="black">
  <meta name="apple-mobile-web-app-title" content="{app['name']}">
  <link rel="apple-touch-icon" href="icons/Icon-192.png">
  <link rel="icon" type="image/png" href="favicon.png"/>
  <title>{app['name']}</title>
  <link rel="manifest" href="manifest.json">
  <style>
    html, body {{ margin: 0; height: 100%; background: {top};
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; }}
    .boot {{ position: fixed; inset: 0; display: flex; flex-direction: column;
      align-items: center; justify-content: center; gap: 14px; color: #fff; }}
    .boot img {{ width: 96px; height: 96px; }}
    .boot div {{ font-size: 30px; font-weight: 900; letter-spacing: -0.5px; }}
  </style>
</head>
<body>
  <div class="boot">
    <img src="icons/Icon-192.png" alt="">
    <div>{app['name']}</div>
  </div>
  <script src="flutter_bootstrap.js" async></script>
</body>
</html>
""")
    write(f'apps/{key}/web/manifest.json', json.dumps({
        'name': app['name'],
        'short_name': app['name'],
        'start_url': '.',
        'display': 'standalone',
        'background_color': top,
        'theme_color': top,
        'description': app['about'],
        'orientation': 'any',
        'prefer_related_applications': False,
        'icons': [
            {'src': 'icons/Icon-192.png', 'sizes': '192x192', 'type': 'image/png'},
            {'src': 'icons/Icon-512.png', 'sizes': '512x512', 'type': 'image/png'},
            {'src': 'icons/Icon-maskable-192.png', 'sizes': '192x192',
             'type': 'image/png', 'purpose': 'maskable'},
            {'src': 'icons/Icon-maskable-512.png', 'sizes': '512x512',
             'type': 'image/png', 'purpose': 'maskable'},
        ],
    }, ensure_ascii=False, indent=2) + '\n')


def ios(key, app):
    path = f'apps/{key}/ios/Runner/Info.plist'
    if not os.path.exists(os.path.join(ROOT, path)):
        return
    s = read(path)
    s = re.sub(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*', rf'\g<1>{app["name"]}', s)
    if app['location'] and 'NSLocationWhenInUseUsageDescription' not in s:
        s = s.replace('<dict>', '<dict>\n\t<key>NSLocationWhenInUseUsageDescription</key>\n'
                      '\t<string>Yetkazish manzili va masofani aniqlash uchun.</string>', 1)
    write(path, s)


def main():
    apps = json.load(open(os.path.join(ROOT, 'tool', 'apps.json'), encoding='utf-8'))
    for key, app in apps.items():
        base = f'apps/{key}'
        about_lower = app['about'][0].lower() + app['about'][1:]
        write(f'{base}/pubspec.yaml', PUBSPEC.format(key=key, about=app['about']))
        write(f'{base}/lib/main.dart',
              MAIN.format(key=key, name=app['name'], about_lower=about_lower))
        write(f'{base}/test/app_test.dart', TEST.format(key=key, name=app['name']))
        # Ildizdagi workspace lock va README ishlatiladi.
        for extra in ('pubspec.lock', 'README.md', f'osongo_{key}.iml'):
            p = os.path.join(ROOT, base, extra)
            if os.path.exists(p):
                os.remove(p)
        gradle(key, app)
        manifest(key, app)
        web(key, app)
        ios(key, app)
        print(f'{key}: {app["name"]} ({app["id"]})')


if __name__ == '__main__':
    main()
