# SnapThrift website

React with Vite. It follows the SnapThrift design.

## Run it
1. The first time only: `npm install`
2. Start it: `npm run dev`. Press Ctrl+C to stop.
3. Open http://localhost:5173

## Files
| File or folder | What it does |
|---|---|
| `src/main.jsx` | Starts the website |
| `src/App.jsx` | Every address, and the page it opens |
| `src/api.js` | Sends every request to the backend, and turns its errors into one shape |
| `src/auth.jsx` | Knows who is logged in. Any page can ask with `useAuth()` |
| `src/exampleListings.js` | Made-up listings for the home page, until the backend has real ones |
| `src/hooks.js` | `useTitle` sets the name in the browser tab |
| `src/styles.css` | All colours, type and spacing, and the changes for tablets and phones |
| `src/pages/` | One file for each page |
| `src/components/` | The parts that pages share, such as the header and the form fields |
| `public/photos/` | Free stand-in photos (CC0) |

Links to pages that are not built yet use `Later.jsx`. They look like links and do nothing.

The register and log in pages send their forms to `/api/auth/register` and `/api/auth/login`. The backend does not have these addresses yet.
