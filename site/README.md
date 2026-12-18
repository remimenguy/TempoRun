# TempoRun's site

One static page, served by Cloudflare at https://temporun.remimenguy.site. It presents the app
and links the TestFlight beta. The track scene follows the scroll in `public/app.js`; with Reduce
Motion on, it shows a still frame at 165 steps per minute.

Deploy (from this folder, logged in to Cloudflare). `stamp.py` first gives the script and the
stylesheet a version in their address, so a page never runs with an older copy left in a browser's cache:

```bash
python3 stamp.py && npx wrangler deploy
```

The screens come from the app (simulator captures and one from an iPhone), cut below the status bar.
The song covers are drawn in CSS: they are illustrations, not the real artwork.
