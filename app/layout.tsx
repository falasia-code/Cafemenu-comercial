import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "CafeMenu", description: "Digital menus for cafés and restaurants" };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
