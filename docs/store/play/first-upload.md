# First Android upload (Badral, once, by hand)

Google requires a person to upload the very first app bundle; every later build goes up automatically through
`tools/release-android.sh`. Claude builds the file and tells you where it is.

1. Open the Play Console → **Endless Mahjong: Big Tiles** → **Test and release** → **Production** (or **Testing →
   Internal testing** if you want to try it on your phone first) → **Create new release**.
2. If asked about **Play App Signing**, choose **Use Google-generated key** (the default) and continue.
3. Drag in the file Claude names, e.g. `Builds/android/endless-mahjong-1.0.0.aab`.
4. Release name fills itself (1.0.0). Paste the release notes Claude gives you.
5. Click **Next**, read any warnings (send Claude a screenshot), then **Save**.
6. Before **Send for review**, the left menu shows any unfinished items under **Policy → App content** (privacy
   policy, ads, data safety, target audience, content rating) and **Grow → Store listing**. Claude fills the
   listing by API; the App content forms use the answers in `docs/store/app-store/privacy-answers.md`.
7. **Send for review.** New apps can take up to 7 days.
