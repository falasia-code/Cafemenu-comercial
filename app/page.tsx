import Link from "next/link";
export default function Home() {
  return <><header className="topbar"><div className="brand">Cafe<span style={{color:"#d9b77d"}}>Menu</span></div><Link href="/login">Café owner login →</Link></header>
  <main className="container"><section className="hero"><div><p style={{color:"#d9b77d",letterSpacing:2,fontWeight:700}}>DIGITAL MENU PLATFORM</p><h1>Your menu.<br/>One scan away.</h1><p>Beautiful mobile menus for cafés, restaurants and juice houses. Update prices and products whenever you need.</p><Link className="button" href="/login">Get started</Link></div><div style={{fontSize:110,textAlign:"center"}}>☕</div></section>
  <section className="card"><h2>For café owners</h2><p className="muted">Create your café profile, add products and photos, customize your colours and share your menu with a QR code.</p><Link className="button secondary" href="/login">Open dashboard</Link></section></main><footer className="footer">CafeMenu · Digital menus for modern cafés</footer></>;
}
