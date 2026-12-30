#include <fcitx/addonfactory.h>
#include <fcitx/addoninstance.h>
#include <fcitx/addonmanager.h>
#include <fcitx/instance.h>
#include <fcitx/inputcontext.h>
#include <fcitx-utils/event.h>
#include <fcitx-utils/utf8.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <sys/stat.h>
#include <unistd.h>
#include <cstring>
using namespace fcitx;

class Dictation final : public AddonInstance {
    Instance *instance;
    int fd=-1;
    std::string path;
    std::unique_ptr<EventSourceIO> event;
    std::string handle(const std::string &req) {
        auto *ic=instance->lastFocusedInputContext();
        if (!ic || !ic->hasFocus()) return "none";
        if (ic->capabilityFlags() & CapabilityFlag::PasswordOrSensitive) return "private";
        const auto &id=ic->uuid();
        std::string token(reinterpret_cast<const char*>(id.data()), id.size());
        if (req=="?") return "id:"+token;
        if(req.size()<=16 || req.compare(0,16,token)!=0) return "changed";
        auto text=req.substr(16);
        if (!utf8::validate(text) || text.find_first_of("\r\n\0",0,3)!=std::string::npos) return "invalid";
        // Wayland text-input messages are limited to ~4 KiB.
        for(size_t i=0;i<text.size();) {
            size_t end=std::min(text.size(),i+3000);
            while(end<text.size() && (text[end]&0xc0)==0x80) --end;
            ic->commitString(text.substr(i,end-i));
            i=end;
        }
        return "ok";
    }
    void receive() {
        char buf[65536];
        sockaddr_un peer{};
        socklen_t len=sizeof(peer);
        auto n=recvfrom(fd,buf,sizeof(buf),MSG_TRUNC,(sockaddr*)&peer,&len);
        if(n<=0 || size_t(n)>sizeof(buf) || len>sizeof(peer) || !peer.sun_path[0]) return;
        auto reply=handle(std::string(buf,n));
        sendto(fd,reply.data(),reply.size(),MSG_NOSIGNAL,(sockaddr*)&peer,len);
    }
public:
    explicit Dictation(Instance *i):instance(i) {
        const char *dir=getenv("XDG_RUNTIME_DIR");
        if(!dir) return;
        sockaddr_un a{};
        a.sun_family=AF_UNIX;
        path=std::string(dir)+"/tinyasr-ime.sock";
        if(path.size()>=sizeof(a.sun_path)) return;
        strcpy(a.sun_path,path.c_str());
        fd=socket(AF_UNIX,SOCK_DGRAM|SOCK_NONBLOCK|SOCK_CLOEXEC,0);
        if(fd<0) return;
        unlink(path.c_str());
        if(bind(fd,(sockaddr*)&a,sizeof(a))) {close(fd);fd=-1;return;}
        chmod(path.c_str(),0600);
        event=instance->eventLoop().addIOEvent(fd,IOEventFlag::In,[this](auto*,int,IOEventFlags){
            receive();return true;
        });
    }
    ~Dictation() override {
        event.reset();
        if(fd>=0){close(fd);unlink(path.c_str());}
    }
};
class Factory final : public AddonFactory {
    AddonInstance *create(AddonManager *m) override { return new Dictation(m->instance()); }
};
FCITX_ADDON_FACTORY_V2(tinyasr,Factory)
