# DEAD RUSH : ZOMBIE GAME

2D zombie driving game for Android and PC, made with Godot 4.8 (GL Compatibility).
5 levels of 5000 m, 5 cars (two of them trucks), 20 garages, 360 parts, 69 zombies and bosses.

- App page: https://syedhunainshah233.github.io/dead-rush/
- Privacy policy: https://syedhunainshah233.github.io/dead-rush/privacy.html
- Package: `com.syedtechdevelopers.deadrushzombiegame`

## How the APK is built
Every push to `main` runs `.github/workflows/android.yml`. It imports the project with Godot, builds the APK and the Play Store bundle (AAB) with Google AdMob and Unity Ads mediation, tries the game in an Android emulator (with Google's sample ads) and saves the files in a release. The log and the emulator pictures are in the `build-log` branch.

Without signing secrets the files are signed with the public test key in `ci/` and go to the `ci-build` release: for checking only. The website download and Google Play need the private key.
To sign automatically, add these repository secrets (Settings > Secrets and variables > Actions): `DEADRUSH_KEYSTORE_BASE64`, `DEADRUSH_KEY_ALIAS`, `DEADRUSH_KEYSTORE_PASSWORD`. Never commit the private keystore.

## Ads
Everything is in `scripts/ads.gd`: which ad comes where, and the rules that must stay as they are. On a PC there are no ads.

Leaving the result page (DRIVE AGAIN, GARAGE, NEXT LEVEL, menu or BACK) shows one full-screen ad every time. START, DRIVE and RESTART start the match at once: the Google Play Ads policy does not allow a full-screen ad at the beginning of a level. With `AD_BEFORE_MATCH = true` the ad moves back to START and DRIVE.

## Run it on a PC
Import `project.godot` in Godot 4.8 and press F5.

`FLOW.md` explains the levels, garages, money and scripts (Roman Urdu). `CREDITS.md` lists the sound authors.

© 2026 SyedTechdevelopers
