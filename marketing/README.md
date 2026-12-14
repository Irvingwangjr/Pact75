# Run a Shorts campaign

Each app keeps [its strategy](STRATEGY.md), [decisions](LEARNINGS.md) and campaigns on main. Put the large files in a private Drive folder. The separate growth-data branch holds public upload receipts, observations and a generated report. All branches, PRs, logs and campaign copy in a public repository can be read by anyone. Keep unpublished plans private until you intend to disclose them.

## Connect one app

1. Fill in `accounts.yaml` using the JSON subset of YAML. Set the YouTube handle, channel ID and the Google Drive folder ID for this app. Keep the app's product name. Do not store credentials here.
2. In GitHub, create a `growth` environment restricted to the **main branch**. Add environment secrets `YOUTUBE_OAUTH_JSON` and `DRIVE_OAUTH_JSON`. Each is a JSON object with client_id, client_secret and refresh_token for its own Google OAuth client. Use the YouTube Data API with youtube.readonly and youtube.upload. Use Drive API access to the reviewed files and parent metadata. With drive.file, add masters through the same OAuth app that the runner uses. A file that is visible in a directory listing may still be unreadable to the app.
3. Set `enabled` to true in the reviewed account configuration. Both workflows run only from main. Confirm the repository allows the workflows to push to the growth-data branch. Manually run **Collect YouTube milestones** first. The runner creates the data branch if absent. No account from another app is inherited.
4. Set the repository variable `GROWTH_ENABLED` to `true` to turn on both hourly schedules. Publish checks at minute 17 and analytics at minute 43, UTC. Actions schedules can run late. Set this variable to false to stop scheduled runs. Manual runs remain available.

## Prepare the next cut

Create `marketing/campaigns/<campaign_id>/manifest.json`. Keep IDs unique across languages and cuts. Use the app and channel from accounts.yaml. Replace the sample values, verify the final file hash, review the three declarations for this specific video and include the actual language. A draft cannot publish.

```json
{
  "campaign_id": "example-en-v1",
  "product": "Example",
  "format": "youtube_short",
  "hook": "What happens if you miss Tuesday?",
  "language": "en",
  "duration_seconds": 20,
  "dimensions": [1080, 1920],
  "archive": {
    "master_url": "https://drive.google.com/file/d/FILE_ID/view",
    "sha256": "REPLACE_WITH_64_LOWERCASE_HEX_DIGITS"
  },
  "publication": {
    "status": "draft",
    "channel": "@example",
    "visibility": "public",
    "title": "Example title",
    "description": "Example description",
    "declarations": {
      "selfDeclaredMadeForKids": false,
      "containsSyntheticMedia": true,
      "hasPaidProductPlacement": false
    }
  }
}
```

- For manual release, set status to `ready`. Run `python3 marketing/publish.py --campaign example-en-v1` to check local metadata. In **Publish YouTube Shorts**, select the campaign on main. Leave execute off for validation. To publish publicly, enable execute and type the exact handle including @.
- For automatic release, use status `scheduled` and set `publication.publish_at` to an ISO timestamp with timezone, e.g. `2030-01-02T14:00:00Z`. **Merging a scheduled campaign authorizes public release** on the first enabled run at or after that time, including overdue entries. Set it back to draft before that run to cancel. Use `python3 marketing/publish.py --due` for an offline schedule check. A previously completed schedule remains protected by its receipt.
- To import a public Short, use status `published` and include its `publication.video_id`, URL and actual published_at. Keep its hash and ID in the registry. Use the same channel throughout an experiment. Stop using separate local upload commands once the runner takes over.

## Verify and recover

The runner checks the signed-in channel, Drive ancestry, SHA-256, displayed dimensions and duration. It uses ffprobe from FFmpeg before reserving a new upload. It pushes a unique reservation to `receipts/<sha256>.json` before making an upload request. Never force-push or delete growth-data. If a run stops, inspect YouTube Studio and the receipt before doing anything else.

- **pending** means the outcome is unknown. Look up the upload in Studio. If found, add the verified video_id to the same receipt and set its status to processing through a reviewed correction on growth-data. Keep the original campaign ID and hash. Investigate ambiguous attempts manually.
- **processing** records the ID. Run the workflow with the same campaign, execute, exact handle and reconcile selected to check visibility and processing again. This mode cannot upload. Scheduled entries are also rechecked by the next scheduled run.
- **published** records the verified public URL and publication timestamp. The analytics job joins this receipt to its original manifest. No edit to main is required.

Open `marketing/LEARNINGS.md` on growth-data for the first observation and snapshots at 24h, 72h and seven days. The first sample within two hours of each target counts. A missed window stays empty. Raw counts live in `marketing/analytics/<video_id>.json`. These are public counts. Use Studio separately for retention and separate attribution for installs.

For local verification, run `python3 -B -m unittest discover -s marketing/tests`. Tests use mocks and local bare Git repositories. No live credentials are needed.

## Website conversions

See [the daily report guide](DAILY.md) for channel links, the TestFlight click rate, setup and private report retrieval. This workflow has its own enable switch.
