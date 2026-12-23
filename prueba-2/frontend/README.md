## ✨ Quick Start in `Docker`

> Start the app in Docker

```bash
$ docker compose up --build
```

Run it from `prueba-2/` (see the root README). The React UI is served by nginx on port `8080`, which also proxies `/api/` to the backend.

<br />


**API Server URL** - `src/config/constant.js` 

```javascript
const config = {
    ...
    API_SERVER: '/api/'  // <-- Relative: same origin as the UI
};
```

**Backend projectL** 
```
https://github.com/sleakops/test-app-backend

```

[React Node JS Datta Able](https://appseed.us/product/react-node-js-datta-able) - Provided by [CodedThemes](https://codedthemes.com/) and **AppSeed [App Generator](https://appseed.us/app-generator)**.



