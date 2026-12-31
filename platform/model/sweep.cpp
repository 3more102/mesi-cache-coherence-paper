// Serialized, blocking transaction model. No dependency on RTL internals.
#include <algorithm>
#include <array>
#include <cstdint>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;
using Count = int64_t;
constexpr int MaxP = 16, MaxW = 16, Lines = 32, Sets = 4;
enum State { I, S, E, M, O };
bool dirty(State s) { return s == M || s == O; }
void require(bool x, const char *msg) {
    if (!x) throw runtime_error(msg);
}

struct Config {
    string workload, protocol = "MESI", policy = "line";
    int ports = 4, words = 8, bus = 3, mem = 0, seed = 1, n = 512;
    int ways = 1, threshold = 3, gate = 1, jitter = 0;
    string arb = "rr", replacement = "lru";
};

struct Request {
    int p, addr, val;
    bool write;
    Count release;
    int extra;
};
struct Tag {
    int line = -1, born = 0, used = 0;
    array<State, MaxW> state{};
    array<int, MaxW> data{};
};
struct Monitor {
    int writer = -1, confidence = 0, mask = 0;
    bool split = false;
    Count transfers = 0, invalidated = 0, accesses = 0, waiting = 0, phases = 0;
};
struct Metrics {
    Count ownership = 0, transfers = 0, inv = 0, copies = 0, wb = 0, memreads = 0;
    Count c2c = 0, hits = 0, local = 0, splits = 0, busy = 0, phases = 0;
    Count wait = 0, maxwait = 0, maxdelay = 0, cycles = 0, upgrades = 0;
    array<Count, MaxP> delay{}, count{};
    vector<Count> latency;
};

struct Machine {
    Config c;
    array<array<array<Tag,2>,Sets>,MaxP> cache{};
    array<array<int,MaxW>,Lines> memory{}, oracle{};
    array<Monitor,Lines> mon{};
    Metrics m;
    int stamp = 0;
    uint16_t lfsr = 0xace1;
    explicit Machine(Config config) : c(config) {
        for (auto &h : mon) h.split = c.policy == "word";
    }
    bool present(const Tag &t) const {
        if (t.line < 0) return false;
        if (!mon[t.line].split) return t.state[0] != I;
        return any_of(t.state.begin(), t.state.begin()+c.words, [](State s){return s != I;});
    }
    Tag *find(int p, int line) {
        for (auto &t : cache[p][line%Sets]) if (t.line == line) return &t;
        return nullptr;
    }
    // Validate every modified line, including victim lines. Other lines do not change.
    void check(int l) {
        array<int,MaxW> valid{}, exclusive{}, owners{};
        bool split = mon[l].split;
        for (int p=0; p<c.ports; ++p) {
            Tag *t = find(p,l);
            if (!t) continue;
            for (int w=0; w<c.words; ++w) {
                State s=t->state[split ? w : 0];
                if (s == I) continue;
                require(t->data[w] == oracle[l][w],"stale copy");
                require(s != O || c.protocol=="MOESI","illegal O");
                require(s != E || c.protocol!="MSI","illegal E");
                ++valid[w];
                exclusive[w] += s==E || s==M;
                owners[w] += dirty(s);
            }
        }
        for (int w=0; w<c.words; ++w) {
            require(owners[w]<=1 && (!exclusive[w] || valid[w]==1),"SWMR violation");
            require(owners[w] || memory[l][w]==oracle[l][w],"lost write");
        }
    }
    void charge(int l, bool memory_op, int extra) {
        m.busy += c.bus + extra + (memory_op ? c.mem : 0);
        ++m.phases;
        ++mon[l].phases;
    }
    void flush(Tag &t, int sector) {
        int l=t.line;
        if (mon[l].split) memory[l][sector]=t.data[sector];
        else memory[l]=t.data;
        ++m.wb;
    }
    Tag &allocate(int p, int l, int extra) {
        auto &set=cache[p][l%Sets];
        int i=0;
        if (c.ways==2 && present(set[0])) {
            if (!present(set[1])) i=1;
            else if (c.replacement=="fifo") i=set[1].born < set[0].born;
            else if (c.replacement=="lru") i=set[1].used < set[0].used;
            else {
                i=lfsr&1;
            }
        }
        Tag &t=set[i];
        if (present(t)) {
            int old=t.line;
            for(int k=0;k<(mon[old].split ? c.words : 1);++k)
                if (dirty(t.state[k])) {
                    flush(t,k);
                    charge(old,true,extra);
                }
            t=Tag{};
            check(old);
        }
        t=Tag{};
        t.line=l;
        t.born=stamp;
        return t;
    }
    void access(const Request &r, Count wait) {
        int l=r.addr/c.words, w=r.addr%c.words;
        auto &h=mon[l];
        ++h.accesses;
        h.waiting+=wait;
        ++stamp;
        int k=h.split ? w : 0;
        Tag *t=find(r.p,l);
        if (!t) t=&allocate(r.p,l,r.extra);
        else if (!present(*t)) t->born=stamp;
        t->used=stamp;
        State &s=t->state[k];
        bool hit=s!=I;
        m.hits+=hit;
        bool local=hit && (!r.write || s==E || s==M);
        m.local+=local;
        if (!local) {
            m.ownership+=r.write;
            m.upgrades+=hit && r.write;
            Tag *source=nullptr;
            int peers=0; bool intervention=false;
            for (int p=0;p<c.ports;++p) {
                if (p==r.p) continue;
                auto *u=find(p,l);
                if (!u || u->state[k]==I) continue;
                ++peers;
                State &other=u->state[k];
                if (!source || dirty(other)) source=u;
                if (r.write) {
                    m.transfers+=other==M || other==O || other==E;
                    other=I;
                } else if (dirty(other)) {
                    if (c.protocol=="MOESI") other=O;
                    else {
                        intervention=true; flush(*u,k);
                        other=S;
                    }
                } else other=S;
            }
            if (r.write && peers) {
                ++m.inv;
                m.copies+=peers;
                h.invalidated+=peers;
            }
            if (!hit) {
                lfsr=(lfsr<<1)|(((lfsr>>15)^(lfsr>>13)^(lfsr>>12)^(lfsr>>10))&1);
                const auto &src=source ? source->data : memory[l];
                if (h.split) t->data[w]=src[w];
                else t->data=src;
                if (source) ++m.c2c;
                else ++m.memreads;
            }
            // In MESI/MSI a read of dirty data flushes in the snoop phase.
            charge(l,(!hit && !source) || intervention,r.extra);
            s=r.write ? M : (peers || c.protocol=="MSI" ? S : E);
        }
        if (r.write) {
            t->data[w]=oracle[l][w]=r.val;
            s=M;
            int bit=1<<w;
            if (h.writer!=r.p) {
                if (h.writer>=0 && !local) {
                    ++h.transfers;
                    bool evidence=!(bit & h.mask) && wait>=c.gate;
                    h.confidence=clamp(h.confidence+(evidence?1:-1),0,3);
                }
                h.writer=r.p;
                h.mask=bit;
            } else h.mask|=bit;
            if (c.policy=="adaptive" && !h.split && h.confidence>=c.threshold) {
                // Serialized conversion, sole M copy at this point.
                flush(*t,0);
                charge(l,true,r.extra);
                t->state.fill(I);
                ++m.inv; ++m.copies; ++h.invalidated;
                h.split=true;
                ++m.splits;
            }
        } else require(t->data[w]==oracle[l][w],"read mismatch");
        check(l);
    }
};
using Trace = array<vector<Request>,MaxP>;
Trace generate(const Config &c) {
    Trace q;
    uint32_t x=uint32_t(c.seed) + 0x9e3779b9u*uint32_t(c.ports);
    auto rnd=[&](unsigned n){ x^=x<<13; x^=x>>17; x^=x<<5; return x%n; };
    Count release=0;
    for(int i=0;i<c.n;++i) {
        int p=i%c.ports, round=i/c.ports, a=p;
        bool wr=true;
        auto &w=c.workload;
        if (w=="true") a=0;
        else if (w=="mixed") a=round%4==3 ? 0 : p;
        else if (w=="producer") { a=round%4; wr=p==0; }
        else if (w=="reads" || w=="writes" || w=="random") {
            a=rnd((w=="random" ? Lines : 4)*c.words);
            wr=rnd(100)<(w=="reads" ? 10u : w=="writes" ? 90u : 50u);
        } else if (w=="bursty") release=i/32*160;
        else if (w=="paced") release=i*5;
        else if (w=="hotspot") a=rnd(10)<8 ? 0 : p;
        else if (w=="evict") a=Sets*(round%3)*c.words+p;
        else if (w=="irregular") { release+=rnd(9); a=rnd(c.words); wr=rnd(2); }
        else if (w=="sync") { a=round%2 ? 0 : p; wr=round%2==0 || p==0; }
        else if (w=="private") a=p*c.words;
        else if (w=="conflict") a=Sets*(round%5==4 ? 2 : round%2)*c.words+p;
        else require(w=="false","bad workload");
        q[p].push_back({p,a,i+1,wr,release,int(rnd(c.jitter+1))});
    }
    return q;
}

Metrics simulate(const Config &c, bool warm=false) {
    auto q=generate(c);
    Machine d(c);
    int turn=0;
    if (warm) {
        for(int p=c.ports-1;p>=0;--p) d.access({p,q[p][0].addr,0,false,0,0},0);
        turn=1;
        d.m=Metrics{};
    }
    auto &m=d.m;
    array<int,MaxP> index{};
    array<Count,MaxP> offer{};
    auto refresh=[&](int p){
        offer[p]=index[p]==int(q[p].size()) ? INT64_MAX : max(m.cycles,q[p][index[p]].release);
    };
    for(int p=0;p<c.ports;++p) refresh(p);
    for(int i=0;i<c.n;++i) {
        m.cycles=max(m.cycles,*min_element(offer.begin(),offer.begin()+c.ports));
        int best=-1;
        for(int j=0;j<c.ports;++j) {
            int p=c.arb=="fixed" ? j : (turn+j)%c.ports;
            if (offer[p]>m.cycles) continue;
            if (best<0 || (c.arb=="age" && offer[p]<offer[best]) ||
                (c.arb=="fair" && m.cycles-offer[p]>=c.ports && m.cycles-offer[best]<c.ports)) best=p;
        }
        require(best>=0,"no grant");
        int p=best;
        auto &r=q[p][index[p]++];
        Count wait=m.cycles-offer[p], before=m.busy;
        d.access(r,wait);
        m.cycles+=1+m.busy-before;
        Count latency=m.cycles-offer[p];
        m.wait+=wait;
        m.maxwait=max(m.maxwait,wait);
        m.maxdelay=max(m.maxdelay,latency-1);
        m.latency.push_back(latency);
        m.delay[p]+=latency;
        ++m.count[p];
        refresh(p);
        turn=(p+1)%c.ports;
    }
    for(int l=0;l<Lines;++l) d.check(l);
    require(m.busy+c.n<=m.cycles && m.local+m.phases>=c.n,"accounting");
    require(m.memreads+m.c2c+m.hits==c.n,"refill accounting");
    sort(m.latency.begin(),m.latency.end());
    return m;
}

void report(const Config &c) {
    auto m=simulate(c);
    double n=c.n,sum=0,sq=0;
    for(int i=0;i<c.ports;++i) {
        double v=double(m.count[i])/m.delay[i];
        sum+=v; sq+=v*v;
    }
    auto pct=[&](int v){return m.latency[(c.n*v+99)/100-1];};
    cout<<c.workload<<','<<c.protocol<<','<<c.policy<<','<<c.ports<<','<<c.words<<','<<c.bus<<','
        <<c.mem<<','<<c.seed<<','<<c.ways<<','<<c.threshold<<','<<c.gate<<','<<c.jitter<<','
        <<c.arb<<','<<c.replacement<<','<<c.n<<','<<m.cycles<<','<<n/m.cycles<<','
        <<(m.wait+m.busy+n)/n<<','<<pct(50)<<','<<pct(95)<<','<<pct(99)<<','
        <<m.hits<<','<<m.hits/n<<','<<1-m.hits/n<<','<<m.local<<','<<m.busy<<','
        <<double(m.busy)/m.cycles<<','<<m.phases<<','<<m.ownership<<','<<m.transfers<<','
        <<m.upgrades<<','<<m.inv<<','<<m.copies<<','<<m.memreads<<','<<m.wb<<','<<m.c2c<<','
        <<m.splits<<','<<m.wait<<','<<m.maxwait<<','<<sum*sum/(c.ports*sq)<<'\n';
}

void baseline() {
    cout<<"ports,bus_cycles,mode,requests,window_cycles,ownership,invalidation_events,invalidated_copies,writebacks,busy_cycles,total_wait,total_service,peak_wait,peak_offer_to_response\n";
    for (int p:{2,4}) for(int b:{1,3,6}) for(int mode:{0,1}) {
        Config c{mode?"false":"private"};
        c.words=4; c.ports=p; c.bus=b; c.n=64;
        auto m=simulate(c,true);
        cout<<p<<','<<b<<','<<mode<<",64,"<<m.cycles<<','<<m.ownership<<','<<m.inv<<','<<m.copies<<','
            <<m.wb<<','<<m.busy<<','<<m.wait<<','<<m.busy<<','<<m.maxwait<<','<<m.maxdelay<<'\n';
    }
}
int main(int argc,char **argv) {
    if (argc==2 && string(argv[1])=="baseline") { baseline(); return 0; }
    require(argc==1,"usage: sweep [baseline]");
    cout<<fixed<<setprecision(8);
    cout<<"workload,protocol,policy,ports,words,bus,mem,seed,ways,threshold,gate,jitter,arb,replacement,requests,cycles,throughput,mean_latency,p50,p95,p99,hits,hit_rate,miss_rate,local,busy,bus_util,phases,ownership,transfers,upgrades,invalidation_events,copies,memreads,writebacks,c2c,splits,total_wait,max_wait,jain\n";
    for(int p:{2,4,8}) for(string w:{"private","false","true","mixed","producer","reads","writes",
                                      "random","bursty","paced","hotspot","evict","irregular","sync"}) {
        int seeds=w=="random" ? 8 : (w=="reads" || w=="writes" || w=="hotspot" || w=="irregular" ? 5 : 1);
        for(int seed=1;seed<=seeds;++seed) for(string proto:{"MSI","MESI","MOESI"})
            for(string policy:{"line","adaptive","word"}) {
                Config c{w,proto,policy};
                c.ports=p; c.seed=seed;
                if(w=="random") c.n=44032;
                report(c);
            }
    }
    for(int p:{2,4,8,16}) for(string w:{"false","true","mixed","conflict","irregular"}) {
        Config c{w}; c.ports=p; c.words=16;
        for(string policy:{"line","adaptive","word"}) {
            c.policy=policy;
            for (int b:{1,3,6}) for(int mem:{0,5}) {
                Config t=c; t.bus=b; t.mem=mem; report(t);
            }
            for(string arb:{"age","fixed","fair","rr"}) {
                Config t=c; t.arb=arb; t.jitter=3; report(t);
            }
            if (w=="conflict") for(string replacement:{"lru","fifo","random"}) {
                Config t=c; t.ways=2; t.replacement=replacement; report(t);
            }
            if (policy=="adaptive") for(int threshold:{1,2,3}) for(int gate:{0,1,8}) {
                if (threshold==3 && gate==1) continue;
                Config t=c; t.gate=gate; t.threshold=threshold; report(t);
            }
        }
    }
}
