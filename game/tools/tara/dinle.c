#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <time.h>
typedef void (*F)(void); typedef F (*G)(const unsigned char*);
static void (*rl)(unsigned); static void (*rs)(unsigned,int,const char*const*,const int*); static void (*ra)(unsigned,unsigned);
static char *src[200000]; static unsigned vs[200000];
static void hs(unsigned s,int n,const char*const*a,const int*l){ size_t t=1; for(int i=0;i<n;i++) t+=l&&l[i]>=0?l[i]:strlen(a[i]); char*b=malloc(t);*b=0; size_t p=0; for(int i=0;i<n;i++){size_t k=l&&l[i]>=0?l[i]:strlen(a[i]); memcpy(b+p,a[i],k);p+=k;} b[p]=0; if(s<200000){free(src[s]);src[s]=b;} rs(s,n,a,l);}
static void ha(unsigned p,unsigned s){ if(p<200000&&s<200000&&!vs[p]) vs[p]=s; else if(p<200000) {} ra(p,s);}
static int cnt; 
static void hl(unsigned p){ struct timespec a,b; clock_gettime(CLOCK_MONOTONIC,&a); rl(p); clock_gettime(CLOCK_MONOTONIC,&b);
 double ms=(b.tv_sec-a.tv_sec)*1e3+(b.tv_nsec-a.tv_nsec)/1e6; char fn[300]; sprintf(fn,"%s/p%05d.txt",getenv("GLD"),cnt); FILE*f=fopen(fn,"w"); if(f&&vs[p]&&src[vs[p]]) fputs(src[vs[p]],f); if(f)fclose(f); printf("GLD|%d %.1f\n",cnt,ms); fflush(stdout); cnt++; }
static F w(const char*n,F r){ if(!strcmp(n,"glLinkProgram")){rl=(void*)r;return (F)hl;} if(!strcmp(n,"glShaderSource")){rs=(void*)r;return (F)hs;} if(!strcmp(n,"glAttachShader")){ra=(void*)r;return (F)ha;} return r;}
static G r1,r2,r3;
static F p1(const unsigned char*n){return w((char*)n,r1(n));} static F p2(const unsigned char*n){return w((char*)n,r2(n));} static F p3(const unsigned char*n){return w((char*)n,r3(n));}
extern void*__libc_dlsym(void*,const char*);
void*dlsym(void*h,const char*n){ static void*(*real)(void*,const char*); if(!real) real=dlvsym(RTLD_NEXT,"dlsym","GLIBC_2.2.5"); void*r=real(h,n); if(r&&!strcmp(n,"glXGetProcAddressARB")){r1=r;return p1;} if(r&&!strcmp(n,"glXGetProcAddress")){r2=r;return p2;} if(r&&!strcmp(n,"eglGetProcAddress")){r3=r;return p3;} return r?(void*)w(n,(F)r):r;}
