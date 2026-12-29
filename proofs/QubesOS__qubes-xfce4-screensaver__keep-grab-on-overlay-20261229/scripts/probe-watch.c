/* sample the grabs every ms and print each sample where a grab that was held is free */
#include <stdio.h>
#include <time.h>
#include <unistd.h>
#include <X11/Xlib.h>
static const char *nm(int s){return s==GrabSuccess?"GrabSuccess":s==AlreadyGrabbed?"AlreadyGrabbed":"other";}
int main(void){
  Display *d=XOpenDisplay(NULL); Window r=DefaultRootWindow(d); int kh=0,ph=0;
  for(;;){
    int k=XGrabKeyboard(d,r,False,GrabModeAsync,GrabModeAsync,CurrentTime);
    int p=XGrabPointer(d,r,False,ButtonPressMask,GrabModeAsync,GrabModeAsync,None,None,CurrentTime);
    if(k==GrabSuccess)XUngrabKeyboard(d,CurrentTime);
    if(p==GrabSuccess)XUngrabPointer(d,CurrentTime);
    XFlush(d);
    if((kh&&k==GrabSuccess)||(ph&&p==GrabSuccess)){struct timespec t;clock_gettime(CLOCK_REALTIME,&t);struct tm tm;localtime_r(&t.tv_sec,&tm);
      printf("%02d:%02d:%02d.%03ld probe_kbd=%s probe_ptr=%s\n",tm.tm_hour,tm.tm_min,tm.tm_sec,t.tv_nsec/1000000,nm(k),nm(p));fflush(stdout);}
    kh=k==AlreadyGrabbed; ph=p==AlreadyGrabbed; usleep(1000);
  }
}
