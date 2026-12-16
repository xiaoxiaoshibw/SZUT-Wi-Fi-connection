#include <IOKit/pwr_mgt/IOPMLib.h>
#include <IOKit/IOMessage.h>
#include <dispatch/dispatch.h>
#include <notify.h>
#include <notify_keys.h>
#include <spawn.h>
#include <signal.h>
#include <sys/wait.h>
#include <unistd.h>
#include <stdlib.h>
#include <errno.h>

static io_connect_t root;
static dispatch_source_t timer;
static char *worker;
static unsigned retries, generation;
static int asleep, busy, pending;
static char *reason;
extern char **environ;

// All state changes run on the main queue. The timer is one-shot.
static void arm(int seconds) {
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, seconds*NSEC_PER_SEC),
                              DISPATCH_TIME_FOREVER, 200*NSEC_PER_MSEC);
}
static void event(char *name, int delay) {
    if (asleep) return;
    generation++; reason = name;
    retries = 0;
    pending = 0;
    arm(delay);
}
static void launch(void) {
    if (asleep) return;
    if (busy) {pending = 1; return;}
    busy = 1;
    unsigned current = generation; char *label = reason;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0), ^{
        char *args[] = {worker,"--check",label,NULL};
        pid_t pid;
        int status = 0, retry = 0;
        if (!posix_spawn(&pid,worker,NULL,NULL,args,environ)) {
            pid_t result;
            do {result=waitpid(pid,&status,0);} while(result<0 && errno==EINTR);
            retry = result==pid && WIFEXITED(status) && WEXITSTATUS(status)==75;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            busy = 0;
            if (asleep) return;
            if (pending) {pending=0; arm(0);}
            else if (retry && current==generation && retries<2) {arm(retries++ ? 12:5);}
        });
    });
}
static void power(void *ctx,io_service_t s,natural_t m,void *arg) {
    if (m==kIOMessageSystemHasPoweredOn) {asleep=0; event("唤醒",3);}
    if (m==kIOMessageSystemWillSleep) {asleep=1; pending=0;}
    if (m==kIOMessageSystemWillSleep || m==kIOMessageCanSystemSleep)
        IOAllowPowerChange(root,(long)arg);
}
int main(int argc,char **argv) {
    if (argc!=2 || access(argv[1],X_OK)) return 2;
    worker=argv[1];
    dispatch_queue_t q=dispatch_get_main_queue();
    timer=dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,0,0,q);
    dispatch_source_set_event_handler(timer,^{launch();});
    dispatch_resume(timer);
    IONotificationPortRef port;
    io_object_t notifier;
    root=IORegisterForSystemPower(NULL,&port,power,&notifier);
    if (!root) return 3;
    IONotificationPortSetDispatchQueue(port,q);
    int token;
    if (notify_register_dispatch(kNotifySCNetworkChange,&token,q,^(int t){event("网络变化",3);})) return 4;
    signal(SIGUSR1,SIG_IGN);
    dispatch_source_t manual=dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL,SIGUSR1,0,q);
    dispatch_source_set_event_handler(manual,^{event("手动",0);});
    dispatch_resume(manual);
    event("启动",3);
    dispatch_main();
}
