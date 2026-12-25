import { createClient } from "@/lib/supabase/server";
import Link from "next/link";
export default async function PublicMenu({params}:{params:Promise<{slug:string}>}) {
 const {slug}=await params; const supabase=await createClient();
 const {data:cafe}=await supabase.from("cafes").select("*").eq("slug",slug).eq("published",true).maybeSingle();
 if(!cafe)return <main className="container"><div className="card"><h1>Menu not found</h1><p className="muted">This café menu may be unpublished or the address may be incorrect.</p><Link href="/">CafeMenu home</Link></div></main>;
 const [{data:categories},{data:products}]=await Promise.all([
  supabase.from("categories").select("*").eq("cafe_id",cafe.id).order("sort_order"),
  supabase.from("products").select("*").eq("cafe_id",cafe.id).eq("available",true).order("sort_order")
 ]);
 const theme={"--primary":cafe.primary_color||"#315b4d","--accent":cafe.accent_color||"#c99b55","--bg":cafe.background_color||"#f7f6f1","--heading":cafe.font_family==="Georgia"?"Georgia":cafe.font_family||"DM Sans"} as React.CSSProperties;
 return <div style={theme}><header className="topbar"><Link href="/" className="brand">CafeMenu</Link><span className="small">Digital menu</span></header><main className="container">
 <section className="hero"><div><p style={{color:"var(--accent)",letterSpacing:2,fontWeight:700}}>WELCOME</p><h1>{cafe.name}</h1><p>{cafe.description}</p><p className="small">{[cafe.address,cafe.hours,cafe.phone].filter(Boolean).join(" · ")}</p></div>{cafe.logo_url?<img src={cafe.logo_url} alt={`${cafe.name} logo`}/>:<div style={{fontSize:100,textAlign:"center"}}>☕</div>}</section>
 <h2 style={{marginTop:28}}>Our menu</h2><div className="chips"><a className="button secondary" href="#all">All items</a>{categories?.map(c=><a key={c.id} className="button secondary" href={`#cat-${c.id}`}>{c.name}</a>)}</div>
 {categories?.map(c=><section key={c.id} id={`cat-${c.id}`}><h2>{c.name}</h2><div className="grid">{products?.filter(p=>p.category_id===c.id).map(p=><article className="product" key={p.id}>{p.photo_url?<img src={p.photo_url} alt={p.name}/>:<div className="placeholder">🍽️</div>}<div className="product-body"><h3>{p.name}</h3><p className="muted small">{p.description}</p><span className="price">{Number(p.price).toLocaleString()} ETB</span></div></article>)}</div></section>)}
 <section id="all"><h2>Other favourites</h2><div className="grid">{products?.filter(p=>!p.category_id).map(p=><article className="product" key={p.id}>{p.photo_url?<img src={p.photo_url} alt={p.name}/>:<div className="placeholder">🍽️</div>}<div className="product-body"><h3>{p.name}</h3><p className="muted small">{p.description}</p><span className="price">{Number(p.price).toLocaleString()} ETB</span></div></article>)}</div></section>
 </main><footer className="footer">Menu powered by CafeMenu</footer></div>;
}
