import type { MetadataRoute } from "next";
import { SITE_URL } from "@/config/landing";

export default function robots(): MetadataRoute.Robots {
  // Halaman dashboard butuh login; hanya halaman publik yang diindeks.
  return { rules: { userAgent: "*", allow: ["/$", "/demo", "/login"], disallow: "/" }, sitemap: `${SITE_URL}/sitemap.xml` };
}
