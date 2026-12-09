import type { MetadataRoute } from "next";
import { SITE_URL } from "@/config/landing";

export default function sitemap(): MetadataRoute.Sitemap {
  return ["/", "/demo", "/login"].map((path) => ({ url: `${SITE_URL}${path}` }));
}
