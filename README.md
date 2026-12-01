# Gather & Flame

Public preview of Gather & Flame, a cooking and entertaining app.

## Deploy to Netlify

Import the GitHub repository into Netlify. Build command: leave blank. Publish directory: `.`.

## Current limitations

The My Kitchen and Party Planner sections use browser localStorage. This is **not** account-based privacy or synchronisation. Do not store sensitive data. Before public release, add authentication, per-user data access controls and cloud storage.

## Apple Watch

Open `watchOS/GatherAndFlame.xcodeproj` in Xcode on a Mac. Select the GatherAndFlame scheme and a watchOS 10 or newer simulator. To run on a paired Apple Watch, choose your development team under Signing & Capabilities and select the watch as the run destination.

The watch app includes an offline copy of the public recipe collection, with ingredients and one-step-at-a-time cooking where the source provides a method. The kitchen timer can be started from the recipe steps or main list. Enable notifications for timer alerts when the screen is asleep.

After editing recipes in `index.html`, run `node watchOS/export-recipes.mjs` from the repository root and commit the updated `watchOS/Recipes.json` with the recipe edits. The watch receives the bundled snapshot in its next build.
