# Golfing With Gorf

First-person golf for Windows, alone or with friends. Swing the club with your mouse, walk or drive to your ball, and play sixteen very different courses.

**This is an early alpha.** It is free, it changes often, and some things will be broken.

### [Download the game](https://github.com/Gorf-Game/Golfing-With-Gorf/releases)

![Friends playing the 5th hole](pictures/friends.jpg)

| | |
|---|---|
| ![Sakurane, in cherry blossom](pictures/sakurane.jpg) | ![Northlight, under the northern lights](pictures/northlight.jpg) |
| ![Thornveld, on the savanna](pictures/thornveld.jpg) | ![Greyspire, in the mountains in autumn](pictures/greyspire.jpg) |
| ![Heatherdune, in the heather](pictures/heatherdune.jpg) | ![Driving the buggy](pictures/buggy.jpg) |

## What's in it

- **Sixteen 18-hole courses** and a driving range: seaside links, desert, rainforest, mountains, savanna, cherry blossom, northern lights and more.
- **A swing you make yourself.** How far back you go, how fast you swipe and how straight you stay decide the shot. The game learns your usual speed.
- **Play with friends.** Up to four in turns, with stroke play, match play, alternate shot and scramble. Up to eight in free play, where everyone hits when they like.
- **Buggies** to drive and share, a rangefinder, a scorecard in your hand, and wind and slopes to read.
- **Your own golfer,** with hair, clothes, hats and some silly costumes.
- **Career statistics** kept on your own PC, and online leaderboards if you choose to join.

![Some of the golfers](pictures/golfers.jpg)

## Installing

You need 64-bit Windows, a graphics card that supports Vulkan, and a mouse.

1. Download `GolfingWithGorf-Alpha.zip` from the [releases page](https://github.com/Gorf-Game/Golfing-With-Gorf/releases).
2. Unzip the whole folder. The game won't start from inside the zip.
3. Start `GolfingWithGorf.exe`.

Windows may say it doesn't recognise the game, because it isn't signed. Click **More info**, then **Run anyway**.

The game looks for updates when it starts, and an update is used the next time you open it. To remove the game, delete the folder. Your settings and statistics are in `%APPDATA%\Godot\app_userdata\Golfing With Gorf`.

## How to play

Aim with the mouse and scroll to change club. Hold the left button to step up to the ball, sweep the mouse right to take the club back, then swipe left to swing. Left-handed golfers do it the other way round.

- Going further back and swiping faster hits it harder. A little over 100% goes further. A lot over is a gamble.
- Stay level to hit it straight. Drift down and it draws, drift up and it fades.
- The landing marker ignores wind, side slopes and long grass, so allow for those yourself.

| Key | What it does |
|---|---|
| W A S D, Shift, Space | Walk, run, jump |
| E | Get in or out of a buggy |
| B | Call the buggy over |
| F | Go to your ball or the next tee |
| Q, E or scroll | Change club |
| P | Putter |
| Hold C | Add spin, or crouch when you're walking or putting |
| Hold X | Shot type: flop, splash, punch, bump and run |
| T | Practice swing |
| Right click or G | Rangefinder |
| Tab | Scorecard |
| M | Full map |
| Esc | Menu and options |

You can change the keys in **Options**, where **How to play** has the rest.

### With friends

One person hosts a game and shares the four-letter code. Everyone else types it in to join. Everyone needs the same build, so restart the game if it says there's an update.

## Known problems

- **Antivirus:** Windows Defender wrongly removed an earlier version, which was packed differently. If it happens to you, please don't turn your antivirus off. [Tell us](https://github.com/Gorf-Game/Golfing-With-Gorf/issues) the name of the threat it shows.
- **Few computers tried so far:** it has mostly been played on one fast gaming PC. If it's slow, lower **Quality** and **Resolution** in Options.
- **Joining friends:** players connect directly to each other, and some home, school and work networks block that. Trying another network often helps.
- **Eight players:** free play for eight is new and hasn't had a full test over the internet.
- **No gamepad support**, and no Mac or Linux version.

Found something else? [Open an issue](https://github.com/Gorf-Game/Golfing-With-Gorf/issues) with your build number (shown on the title screen), your graphics card and what happened. Press F3 in the game to show the frame rate.

## Your privacy

- In a game with friends, your PC connects straight to theirs, so the players in a group can see each other's internet address. Only share your code with people you trust.
- Leaderboards are up to you. If you join, your player name and best rounds are public and kept by [Talo](https://trytalo.com) until you delete your player. Don't use your full name.
- The game checks GitHub for updates when it starts.

## Credits

Made with [Godot Engine](https://godotengine.org/license). Much of the game was made with the help of AI (Claude).

- **Sounds,** from Freesound: "[Golf Putt.wav](https://freesound.org/people/Gareth_H/sounds/365789/)" by Gareth_H, with the background noise removed ([CC BY-NC 3.0](https://creativecommons.org/licenses/by-nc/3.0/)). Under CC0: clubs by zolopher, birds by richwise, Sacha.Julien, D4XX and straget, splashes by Kraftaggregat, finger snap by Lumineve, snooker balls by Za-Games.
- **Golfers:** built on [Universal Base Characters](https://quaternius.com) by Quaternius (CC0).
- **Font:** Instrument Sans ([SIL Open Font License](third-party/instrument-sans-LICENSE)).
- **Connecting players:** [webrtc-native](https://github.com/godotengine/webrtc-native) and the libraries it uses. Their licences are in the `webrtc` folder of the download.
- **Course maps:** many courses are laid out from map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), under the Open Database License.
- **Heights:** Terrain Tiles by Mapzen: 3DEP and SRTM courtesy of the U.S. Geological Survey, and CDEM, which contains information licensed under the Open Government Licence – Canada; © Environment Agency copyright and/or database right 2015; © Kartverket; LINZ data (CC BY 4.0); EU-DEM, made with Copernicus data funded by the European Union. Skerneside contains modified Copernicus Sentinel data 2025-2026.

Golfing With Gorf is a fan-made hobby project. It isn't connected to any golf club, tour or other game.

## For development

The game is in the `godot` folder of the [`godot-first-hole`](https://github.com/Gorf-Game/Golfing-With-Gorf/tree/godot-first-hole/godot) branch, where its README explains how it works. Updates go out from the `godot-updates` branch. The files here on `main` are the first version, which ran in a browser window.
