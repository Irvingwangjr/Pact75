# Website conversions

Use each link in the matching profile. Shorts descriptions do not support clickable external URLs. A shared profile link identifies the channel, not the video.

| Profile | URL |
| --- | --- |
| YouTube | https://pact75.irvingdeck.top/?utm_source=youtube&utm_campaign=profile |
| TikTok | https://pact75.irvingdeck.top/?utm_source=tiktok&utm_campaign=profile |
| Instagram | https://pact75.irvingdeck.top/?utm_source=instagram&utm_campaign=profile |

Only use a campaign tag for a link placed exclusively for that campaign. Add the lowercase slug to `data-campaigns` and keep it aligned with a manifest directory named `YYYY-MM-DD_slug`. The browser accepts predefined labels only. Unknown labels become `other`. Without an explicit source, recognized referring hosts supply the channel. A visit without either signal is direct or unattributed.

## What to read

Each landing gets a fresh in-memory random ID. A landing counts as converted if a TestFlight click follows it on the same page during the same Shanghai calendar day. The percentage is converted landings divided by tracked landings. Reloads count again. Multiple buttons can be used on one landing, so never add button counts to estimate converted visits. Privacy preferences, blockers and interrupted requests can reduce coverage. Preview domains, QA and automation are excluded.

The app reports unique anonymous installation IDs per event. Opening the app is repeatable, seven stamps can be nonconsecutive and a purchase event can come from a beta. For actual public invitation views and acceptances, check the external testing group in [App Store Connect](https://developer.apple.com/help/app-store-connect/test-a-beta-version/view-and-manage-tester-information). Do not add personal data, match web IDs to app IDs, or estimate per-video installs by dividing unrelated counts.

## Enable a private daily report

1. Match the US PostHog project to both public capture tokens. This deployment shares a project with other products. The report selects only `pact75-web-http` and `pact75-swift-http` events via `$lib`. Missing labels are excluded. These filters separate report data. A project key with query access can still read the entire project. Keep the project numeric ID in GitHub Actions variable `POSTHOG_PROJECT_ID`. Add a project-restricted key with `query:read` as the `growth` environment secret `POSTHOG_QUERY_KEY`. The public capture token cannot query events. Keep the environment limited to main and use the existing YouTube secret for the video snapshot.
2. Install age and gh locally. Generate one X25519 identity per repository with `age-keygen -pq=false -o "$HOME/.config/indie-studio/Pact75-daily.agekey"` under a private directory with age 1.4. For versions without the pq flag, omit -pq=false. Back up the private key securely. Only the output of `age-keygen -y` belongs in the Actions variable `DAILY_REPORT_AGE_RECIPIENT`. Never upload the identity to GitHub.
3. Set `DAILY_REPORT_ENABLED=true` to schedule the report for 08:27 Shanghai time. Run **Encrypted daily report** on main to test it. Supply an optional completed Shanghai date as `YYYY-MM-DD`. The default is yesterday. The YouTube section is a current cumulative snapshot. Missing credentials or failed queries display as unavailable. A successful job confirms delivery and can still contain an unavailable section.
4. Only the encrypted artifact is stored in Actions for 30 days. Run the following inside the checkout to open the latest report on your Mac. Set the directory to an existing private Drive mount before running. The command decrypts locally and does not upload plaintext to GitHub.

```bash
export DAILY_REPORT_DIR="/path/to/your/private/Google Drive/Pact75/Reports"
bash marketing/report.sh --open
```

Supply `--run RUN_ID` to retrieve a particular successful run. Each file is named by run ID and attempt. Set `DAILY_REPORT_ENABLED=false` to stop future scheduled reports. This has no effect on publishing or public YouTube milestones.
