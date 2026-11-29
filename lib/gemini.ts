/** Determine whether a model request hit a provider quota/rate limit. */
export function isGeminiQuotaError(error:unknown):boolean {
 const candidate=error as {status?:number;statusCode?:number;message?:string}|null;
 return candidate?.status===429||candidate?.statusCode===429||/\b429\b|resource.exhausted|quota exceeded|exceeded your current quota|rate.limit/i.test(candidate?.message||'');
}
