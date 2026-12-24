# Golfing With Gorf

First-person golf for up to four players on Windows.

**[Download the game](https://github.com/Gorf-Game/Golfing-With-Gorf/releases/latest)**

Windows may say it doesn't recognise the file, because it isn't signed. Click **More info**, then **Run anyway**.

To play together, one person presses **Host a game** and shares the four-letter code. Everyone else types it and presses **Join with code**.

## For development

- `game.html` is the game. `patch.js` turns it into the desktop version in `app/game` and writes the update files to `site`.
- To publish a change: edit `game.html`, run `npm install` once, then `node patch.js new`, and push. The game picks it up the next time it starts.
- A new exe is only needed when something in `app` outside `app/game` changes: `npm run dist`.
