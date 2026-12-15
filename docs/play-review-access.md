# Google Play review access

This is a regular, isolated demo game profile, not an administrator, not real email verification, and not a way to access real player data. Guest saves and production rankings are not transferred into the demo. Every reviewer sign-in begins with a fresh demo profile; deleting the demo profile does not disable re-entry. Existing players still use their ordinary email link.

Set the runtime variable `PLAY_REVIEW_ENABLED=1` and store a randomly generated 32–128 character ASCII alphanumeric credential only as the server secret `PLAY_REVIEW_CODE`. The feature fails closed by default. Disable it with `PLAY_REVIEW_ENABLED=0`, or rotate the code to invalidate existing demo sessions. Keep reviewer access active while any Google review can occur. Server-side configuration must be applied for changes to take effect. No database migration is required beyond the existing login and game-record schema.

In Play Console, leave the username field blank. Supply the code as the password (or private instructions if the form requires it). English instructions:

> From the lobby, tap Settings → Link email → Google Play review access. Enter the code provided in the Password field, then tap Sign in for review. No email link or one-time code is required. Return to the lobby to play and open Rank. You can sign in again with the same code after deleting the demo profile.
