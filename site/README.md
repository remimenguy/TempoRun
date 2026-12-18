# TempoRun's site

One static page, served by Cloudflare at https://temporun.remimenguy.site. It presents the app
and links the TestFlight beta. The track scene follows the scroll in `public/app.js`; with Reduce
Motion on, it shows a still frame at 165 steps per minute.

Deploy (from this folder, logged in to Cloudflare):

```bash
npx wrangler deploy
```

The screens come from the app (simulator captures and one from an iPhone), cut below the status bar.
The song covers are drawn in CSS: they are illustrations, not the real artwork.
