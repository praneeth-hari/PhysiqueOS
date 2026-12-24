# Tests on a phone

What automated tests cannot show. Nothing here has been run yet. Use the
**release** APK: shrinking and signing change behaviour that a debug build
hides. Phones: at least one with Android 12, one with 14, and one with 15 or
16; one small screen; one from Samsung or Xiaomi, which stop apps hard.

Write the phone, the Android version and pass or fail next to each test.

## First: install and data

| # | Do | Expect | Fails if |
|---|---|---|---|
| 1 | Install, open, finish onboarding | Today, five tabs, PhysiqueOS icon and name everywhere | it stays on the splash screen; "OpenNutriTracker" shows |
| 2 | In onboarding allow crash reports, close the app, open it again | it opens | it stays on the splash screen |
| 3 | Install next to OpenNutriTracker | both work, each with its own data | one replaces the other |
| 4 | Log food, a weight, a workout. Force stop, open | all there | anything is missing |
| 5 | Restart the phone, open | as before | onboarding starts again |
| 6 | Install a newer build over it | all there | anything is missing |
| 7 | Settings → export as JSON. Uninstall. Install, onboard, import | foods, own foods with photos, recipes, favourites, targets, diet, templates, workouts, steps, water, fasting, weight | anything of these is missing |
| 8 | Import the same file again | nothing changes | anything is there twice |
| 9 | Import some other zip, and a half-downloaded one | a message; data unchanged | a crash, or changed data |
| 10 | Export to Drive and to Downloads | the file opens on a computer | an empty file |

## Food and diet

| # | Do | Expect | Fails if |
|---|---|---|---|
| 11 | Flight mode: search "dal", "roti", "chawal", log one | found and logged | an endless spinner |
| 12 | Flight mode: scan a product never seen | a clear message | a crash |
| 13 | Scan five packaged products, in good and poor light | found within seconds | the camera stays black |
| 14 | Refuse the camera, then allow it in the settings | an explanation, then it scans | stuck |
| 15 | Avoid dairy and hide it; search "paneer", "milk", "coconut milk" | dairy hidden, coconut milk stays, the note shows | the note is missing |
| 16 | Speak a meal, in English and in your language | the text appears | a crash without a speech service |
| 17 | Add a photo to your own food | it shows, also after a restart | it is gone |

## Workouts and steps

| # | Do | Expect | Fails if |
|---|---|---|---|
| 18 | Start a workout; lock the phone for 30 minutes; go on | time and sets are right | the workout is lost |
| 19 | Kill the app during a workout, open it | Today offers to go on | the workout is lost |
| 20 | Finish it, close and open the app several times | one activity in the diary | two |
| 21 | Allow Health Connect workouts, with a watch that recorded the same one | the app asks which to keep | both count |
| 22 | Finish one just after midnight | on the day it started | on the wrong day, or twice |
| 37 | Gym → Music: refuse, then allow it in the settings; come back | the songs show; no podcasts or ringtones | stuck on the question |
| 38 | Play a playlist; lock the phone for 10 minutes; use the lock screen's buttons | it goes on; pause and next work | it stops |
| 39 | While it plays: a call, headphones pulled out, the end of a set | it pauses for the first two; the set's sound does not stop it | it plays into the call |
| 40 | While it plays: swipe the app away, then open it | the music goes on, and Music shows the right song | wrong or no song |
| 41 | Diary, after importing a plan: log the next meal, then scroll | it gets a check, the numbers rise and the page stays where it is | it jumps to the top or logs twice |
| 42 | Diary, on yesterday: the scan button | the scanned food is logged on yesterday | it lands on today |
| 43 | Finish a workout, then open Progress | today's square is lit and Workouts went up by one | the old numbers until a restart |
| 44 | Open You, turn "Music while training" off and start a workout, then turn "Always dark" on and off | the player is gone from the workout; the whole app turns dark at once, then follows the phone again | the player still there, or a setting forgotten after a restart |
| 45 | Tap +, add 250 ml of water, then tap + again and "Undo last"; tap + and "Search food"; tap + and "Scan" | the water on Today goes up and down again; the keyboard is up at once; the camera opens | the sheet stays open after adding, or the amount does not change |
| 46 | Close the app fully and open it, once with the phone in light and once in dark mode | black with the "P", then a squat, a bench press and a pull-up slide in and out, then the photo with "Hi NAME, ready to train?"; a tap skips it | a white flash, a jump of the "P", a band that stutters or stays without its photo, or the words over the photo |
| 47 | Gym → the YouTube Music card: Install on a phone without the app, then Allow, turn PhysiqueOS on (if greyed out: app info → ⋮ → Allow restricted settings), play a song in YouTube Music, come back | the card shows the song; previous, pause and next work, also on the workout's player | no song, or a button does nothing |
| 48 | Steps → "Read from Health Connect", allow; walk, come back | the day's steps show, close to the phone's own health app | nothing, or far off |
| 49 | Diary → Edit on a meal → Add a picture (camera, then gallery); close and open the app | the picture shows on that meal and under Meal pictures; deleting it removes both | the app restarts from the camera without it, or it is gone |
| 50 | Today → Add a reminder a few minutes ahead, allow notifications, close the app | a notification around that time, again the next day; a tick on Today is gone the next day | no notification, or a tick that stays |
| 51 | Gym with a plan; then a running workout: tick a set, try 60/90/120 s and Skip | no splits above the week, "Change plan" shows them; the countdown ends with a sound and a vibration | splits shown, or a silent end with app sounds on |
| 52 | Gym → YouTube: search, open a video, "Add to my list", go back, tap it. Then start a workout and tap the YouTube button at the top | it plays in both places; pause and next work; it stops when the app is left; back from the player leaves the page | a black box, error 153, or sound after leaving |
| 53 | In the YouTube app: Share → PhysiqueOS, with the app closed and then open in the background | "Added: …", the video is in Gym → YouTube, and there is one PhysiqueOS in the recent apps | two of them, or nothing is added |
| 23 | The steps list in [STEPS.md](STEPS.md#to-check-on-a-phone) | as written there | negative or doubled steps |

## System

| # | Do | Expect | Fails if |
|---|---|---|---|
| 24 | Daily reminder in 5 minutes, phone locked | it comes | nothing within 15 minutes |
| 25 | The same after a restart, and with battery saving | it comes, maybe late | never |
| 26 | Home screen widget; log food | the figures follow | old figures stay |
| 27 | Largest text and display size; every tab and form | nothing cut off, all buttons work | buttons out of reach |
| 28 | TalkBack: log a food, tick a set | every control has a name | "unlabelled" |
| 29 | Light, dark, Material You | all text readable | text vanishes |
| 30 | Back gesture from every page (Android 14 and up) | one page back | the app closes, input is lost without asking |
| 31 | Turn the phone, split the screen | input stays | input is lost |
| 32 | 7, 30 and 90 days in Progress, after two weeks of use | agrees with the diary | wrong averages |
| 33 | Use it normally for a day; look at battery use | a few percent at most | it is at the top |
| 34 | Two profiles, switch between them | nothing of one in the other | any mixing |
| 35 | Delete all data | onboarding; the other profile is intact | old data comes back |
| 36 | Progress photos: take one, choose one, compare, share, delete | upright, not stretched; none in the gallery app but what the camera itself kept | turned, stretched, or in the gallery |

## Health Connect steps

Off until Google approves. After that, follow
[STEPS.md](STEPS.md#health-connect) and add: a watch's steps show as "Health
Connect", agree with the Health Connect app, and replace the phone's own count
instead of adding to it.
