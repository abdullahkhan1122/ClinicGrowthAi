import * as React from 'react';
import { cn } from '@/lib/utils';
export function Button({className, variant='default', ...props}: React.ButtonHTMLAttributes<HTMLButtonElement> & {variant?:'default'|'outline'|'ghost'}) { return <button className={cn('button', `button-${variant}`, className)} {...props}/>; }
