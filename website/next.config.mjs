const isDev = process.env.NODE_ENV === "development";

/** @type {import('next').NextConfig} */
const nextConfig = {
  async headers() {
    return [
      {
        source: "/media/:file*",
        headers: [
          {
            key: "Cache-Control",
            // Dev: no cache so swapping files reflects immediately
            // Prod: cache forever (filenames should be versioned on update)
            value: isDev
              ? "no-store"
              : "public, max-age=31536000, immutable",
          },
        ],
      },
    ];
  },
};

export default nextConfig;
