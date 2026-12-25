'use client';
import { useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";
export default function Login() {
 const [email,setEmail]=useState(""); const [password,setPassword]=useState(""); const [message,setMessage]=useState(""); const [busy,setBusy]=useState(false);
 async function signIn(e:React.FormEvent){e.preventDefault();setBusy(true);setMessage("");const supabase=createClient();const {error}=await supabase.auth.signInWithPassword({email,password});setBusy(false);if(error)setMessage(error.message);else window.location.href="/dashboard";}
 async function signUp(){setBusy(true);setMessage("");const supabase=createClient();const {data,error}=await supabase.auth.signUp({email,password});setBusy(false);setMessage(error?error.message:(data.session?"Account created.":"Check your email to confirm your account, then sign in."));}
 return <><header className="topbar"><Link className="brand" href="/">CafeMenu</Link><Link href="/">Home</Link></header><main className="container" style={{maxWidth:480}}><div className="card"><h1>Café owner access</h1><p className="muted">Sign in to manage your café menu.</p><form onSubmit={signIn} style={{display:"grid",gap:13}}><label>Email<input type="email" value={email} onChange={e=>setEmail(e.target.value)} required/></label><label>Password<input type="password" value={password} onChange={e=>setPassword(e.target.value)} required minLength={6}/></label><button disabled={busy}>{busy?"Please wait…":"Sign in"}</button></form><button className="secondary" style={{marginTop:10,width:"100%"}} onClick={signUp} disabled={busy}>Create owner account</button>{message&&<p className="small">{message}</p>}</div></main></>;
}
