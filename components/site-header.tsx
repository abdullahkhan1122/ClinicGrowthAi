import Link from 'next/link';
import {ArrowRight} from 'lucide-react';
import {TransitionLink} from '@/components/transition-link';

export function BrandMark(){return <svg viewBox="0 0 40 40" width="30" height="30" fill="none" aria-hidden="true"><circle cx="20" cy="20" r="17" fill="#E8F9FC" stroke="#4DA5BA" strokeWidth="1.4"/><path d="M8 24C14 14 22 9 32 10M7 28C13 20 23 15 34 16M11 32C18 26 26 23 33 23" stroke="#4AA8BE" strokeWidth="2" strokeLinecap="round"/><path d="M11 31c6.5-3 11-4.5 19-4.2A16.7 16.7 0 0 1 11 31Z" fill="#E5B840"/><path d="M13 8c2.5 2 4 4.2 4.7 6.2M29 8c-4.2 5-6.6 11.5-7 18.7" stroke="#99CED9" strokeWidth="1.2" strokeLinecap="round"/></svg>;}

export function Brand({className=''}:{className?:string}) {
 return <Link className={`saas-brand ${className}`} href="/" aria-label="ClinicGrowth AI home"><span className="saas-brand-icon"><BrandMark/></span><span>clinicgrowth<span>ai</span></span></Link>;
}

export function SiteHeader(){
 return <header className="site-header"><div className="saas-nav saas-wrap"><Brand/><nav className="saas-nav-links" aria-label="Main navigation"><Link href="/#how">How it works</Link><Link href="/#services">Services</Link><Link href="/#workspace">For clinics</Link></nav><div className="saas-nav-actions"><TransitionLink className="saas-text-link" href="/live"><span className="header-clinic-word">Clinic </span>sign in</TransitionLink><TransitionLink className="saas-button saas-button-dark" href="/demo">Try the demo <ArrowRight size={17}/></TransitionLink></div></div></header>;
}
