# Development roadmap

## Playtest the offline slice

1. Record first-raid outcomes, times to first fight, extraction success by beacon, sightlines and points where operators get stuck. Rebalance the compact map for a thirty-minute session.
2. Run the desktop and mobile export matrix. Profile AI, shadows, terrain and vegetation on target devices. Tune the low setting and fill touch and controller gaps.
3. Improve pathfinding in the colony and on branches, rivals’ cover scoring and their bird departures. Test full-length play with the Queen, patrol respawns and several concurrent pursuits.
4. Add recoverable profile migrations, crash-interruption tests, per-instance weapon condition and clear primary, secondary, melee and gadget slots. Expand field comparisons and individual attachments.

## Art and base expansion

Follow [the replacement brief](ASSET_REQUIREMENTS.md). Give the headquarters navigable interiors, individual merchant characters, a full projectile training range, a living space, room placement and decorations. Expand crafting and merchant questlines. Build traversal tools on top of tested climbing and landing rules.

## Online milestone

Design a tick-stamped input protocol, stable entity IDs and inventory transactions with idempotent results. Separate the dedicated simulation from cameras, effects and local saves. Establish a two-client integration test before offering an online button. Validate authority, disconnects, reconnects, lag and cheating resistance. Keep offline play independent.

Target 16 players, AI backfill, skill-based solo and duo queues and separate PvE and PvPvE progression. Test 60-second duo bleed-out, crawling, revives, carrying, limited self-revive and teammate spectating. Plan account linking, cross-platform progression, pings, voice channels, mute, block, reporting and moderation before a wider launch.

## New maps

The Back Garden, The Allotments, The Forgotten Park and The Scrapyard are unavailable. Build and validate each location before enabling permanent unlocks with earned acorns. Keep map access free of real-money purchases.
