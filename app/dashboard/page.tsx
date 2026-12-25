import { redirect } from "next/navigation";
import Link from "next/link";
import { createClient } from "@/lib/supabase/server";
import DashboardClient from "./ui";
export default async function Dashboard() {
 const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser(); if(!user)redirect("/login");
 const {data:membership}=await supabase.from("cafe_members").select("cafe_id,role,cafes(*)").eq("user_id",user.id).limit(1).maybeSingle();
 if(!membership) return <><header className="topbar"><Link href="/" className="brand">CafeMenu</Link></header><main className="container"><div className="card"><h1>Welcome to CafeMenu</h1><p>Your account is ready, but it is not linked to a café yet. For this MVP, ask the platform administrator to create your café and membership in Supabase.</p></div></main></>;
 const cafe=(membership as any).cafes;
 const [{data:products},{data:categories}] = await Promise.all([
  supabase.from("products").select("*").eq("cafe_id",membership.cafe_id).order("sort_order"),
  supabase.from("categories").select("*").eq("cafe_id",membership.cafe_id).order("sort_order")
 ]);
 return <DashboardClient cafe={cafe} initialProducts={products||[]} initialCategories={categories||[]} role={membership.role}/>;
}
