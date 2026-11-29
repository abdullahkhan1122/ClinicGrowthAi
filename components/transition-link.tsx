'use client';
import Link, {useLinkStatus} from 'next/link';
import {LoaderCircle} from 'lucide-react';
import type {ComponentProps} from 'react';
function NavigationStatus(){const {pending}=useLinkStatus();return pending?<span className="link-pending" role="status" aria-label="Loading page"><LoaderCircle className="spin" size={18}/></span>:null}
export function TransitionLink({children,...props}:ComponentProps<typeof Link>){return <Link {...props}>{children}<NavigationStatus/></Link>}
