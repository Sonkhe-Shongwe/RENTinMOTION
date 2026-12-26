#pragma once
// Approved E2 bounded, bundled-fictional seed only. No production UI binding yet.
#include "src/application/p7_sandbox/sqlite_repository.h"
#include <QCryptographicHash>
#include <QTemporaryDir>
#include <QMap>
#include <memory>

namespace e2 {
struct Seed {
    p7fiction::FleetRows rows;
    qint64 bookedCents=0;
};
inline std::optional<Seed> parseSeed(const QByteArray &vehicleBytes,const QByteArray &rentalBytes) {
    const auto lines=[](const QByteArray &bytes)->std::optional<QStringList>{
        if(bytes.isEmpty()||bytes.size()>65536||bytes.contains('\0'))return {};
        QString text=QString::fromUtf8(bytes);
        if(text.toUtf8()!=bytes||text.startsWith(QChar::ByteOrderMark))return {};
        text.replace("\r\n","\n");
        if(text.contains('\r'))return {};
        auto result=text.split('\n',Qt::KeepEmptyParts);
        if(result.last().isEmpty())result.removeLast();
        for(const auto &line:result)if(line.isEmpty()||line.size()>1024)return {};
        return result;
    };
    const auto vehicles=lines(vehicleBytes), rentals=lines(rentalBytes);
    if(!vehicles||!rentals)return {};
    const auto idOk=[](const QString &id,const QString &prefix){
        bool ok=false;const auto number=id.mid(1).toLongLong(&ok);
        return ok&&number>0&&number<std::numeric_limits<qint64>::max()&&
            id==prefix+QString("%1").arg(number,3,10,QChar('0'));
    };
    const auto date=[](const QString &s){
        auto d=QDate::fromString(s,Qt::ISODate);
        return d.isValid()&&d.toString(Qt::ISODate)==s?d:QDate();
    };
    const auto flag=[](const QString &s){return s=="0"||s=="1";};
    const auto positiveInt=[](const QString &s){
        bool ok=false;int value=s.toInt(&ok);
        return ok&&value>0&&QString::number(value)==s?value:0;
    };
    Seed out;
    QSet<QString> ids, declaredOccupied, active, rentalIds;
    for(const auto &line:*vehicles){
        const auto f=line.split('|',Qt::KeepEmptyParts);
        if(f.size()!=7)return {};
        const QString prefix=f[0]=="Car"?"C":f[0]=="Motorcycle"?"M":"";
        const auto cents=p7fiction::Repository::cents(f[4]);
        const int spec=positiveInt(f[6]);
        if(prefix.isEmpty()||!idOk(f[1],prefix)||ids.contains(f[1])||
           f[2].trimmed().isEmpty()||f[3].trimmed().isEmpty()||!cents||!flag(f[5])||!spec)return {};
        ids.insert(f[1]);
        if(f[5]=="1")declaredOccupied.insert(f[1]);
        out.rows.vehicles.append({f[1],f[0],f[2],f[3],"ACTIVE",spec,*cents});
    }
    for(const auto &line:*rentals){
        const auto f=line.split('|',Qt::KeepEmptyParts);
        if(f.size()!=13||f[0]!="Rental"||!idOk(f[1],"R")||rentalIds.contains(f[1])||
           !ids.contains(f[4])||!flag(f[11])||!flag(f[12]))return {};
        const bool returned=f[11]=="1", archived=f[12]=="1";
        const auto start=date(f[5]), expected=date(f[6]), actual=date(f[7]);
        const int days=positiveInt(f[8]);
        const auto daily=p7fiction::Repository::cents(f[9]), total=p7fiction::Repository::cents(f[10]);
        if(!start.isValid()||!expected.isValid()||days<1||days>365||
           expected!=start.addDays(days)||!daily||!total||
           *daily>std::numeric_limits<qint64>::max()/days||*daily*days!=*total||
           (archived&&!returned)||(returned&&(!actual.isValid()||actual<start))||
           (!returned&&(!f[7].isEmpty()||active.contains(f[4])))||
           *total>std::numeric_limits<qint64>::max()-out.bookedCents)return {};
        if(!returned)active.insert(f[4]);
        rentalIds.insert(f[1]);
        out.bookedCents+=*total;
        // Contact columns are intentionally never copied into SQL or DTOs.
        out.rows.rentals.append({f[1],f[4],archived?"ARCHIVED":returned?"RETURNED":"ACTIVE",
                                start,expected,actual,days,*daily,*total});
    }
    if(active!=declaredOccupied)return {};
    return out;
}

class SeedWorkspace final {
    static void addRentalHistory(Seed &seed,const QDate &today) {
        // Body configurations selected for the catalogue. Keep model keys and
        // photo assignments compatible with the baseline.
        const QSet<QString> fiveDoors={"i20","Swift","Picanto","Fortuner","Corolla Cross","Staria",
            "Polo","CX-5","Kiger","Jolion","Tiggo 4","Wrangler","Caddy","Starlet","Creta","Mazda3",
            "Grand i10","Magnite","Urban Cruiser","EcoSport","T-Cross","Golf GTI","G-Class","RS6 Avant",
            "Golf R","Civic Type R","Range Rover Sport","Defender","Land Cruiser Prado","RX","X5","GLC",
            "Q5","XC60","Atto 3","Kwid","Corsa","Qashqai","Tucson","A 45"};
        const QSet<QString> threeDoors={"Jimny","GR Yaris","Cooper"};
        const QSet<QString> twoDoors={"M4","911","Mustang GT","GR Supra","GT-R","R8"};
        QHash<QString,qint64> rates;
        for(auto &v:seed.rows.vehicles) {
            if(v.kind=="Car") {
                if(fiveDoors.contains(v.model))v.spec=5;
                else if(threeDoors.contains(v.model))v.spec=3;
                else if(twoDoors.contains(v.model))v.spec=2;
            }
            rates.insert(v.id,v.rateCents);
        }
        seed.rows.rentals.clear();
        seed.bookedCents=0;
        struct Contract { const char *vehicle; int pickup; int days; int returnOffset; const char *status; };
        const Contract history[]={
            {"C004",-88,4,0,"ARCHIVED"}, {"C002",-83,6,1,"ARCHIVED"}, {"C008",-78,3,0,"RETURNED"},
            {"M002",-73,2,0,"RETURNED"}, {"C005",-68,7,-1,"ARCHIVED"}, {"C002",-62,4,0,"RETURNED"},
            {"C007",-56,5,1,"RETURNED"}, {"M001",-51,3,0,"ARCHIVED"}, {"C003",-46,6,-1,"RETURNED"},
            {"C008",-41,4,0,"RETURNED"}, {"C009",-36,6,0,"RETURNED"}, {"C004",-31,3,1,"ARCHIVED"},
            {"C027",-28,4,0,"RETURNED"}, {"C002",-24,5,0,"RETURNED"}, {"C005",-21,2,0,"RETURNED"},
            {"M002",-18,3,0,"RETURNED"}, {"C008",-16,5,-1,"RETURNED"}, {"C004",-12,2,0,"RETURNED"},
            {"C002",-9,5,0,"RETURNED"}, {"M001",-7,3,0,"RETURNED"}, {"C005",-5,3,0,"RETURNED"},
            {"C003",-4,2,0,"ARCHIVED"}, {"C008",-3,2,0,"RETURNED"}, {"C004",-2,2,0,"RETURNED"},
            {"C002",-3,2,0,"ACTIVE"}, {"C007",-2,2,0,"ACTIVE"}, {"M001",-1,4,0,"ACTIVE"}
        };
        for(const auto &contract:history) {
            const QString vehicle=QString::fromLatin1(contract.vehicle),status=QString::fromLatin1(contract.status);
            const QDate start=today.addDays(contract.pickup),expected=start.addDays(contract.days);
            const auto rate=rates.value(vehicle);
            seed.rows.rentals.append({QStringLiteral("R%1").arg(400+seed.rows.rentals.size()),vehicle,status,start,expected,
                status=="ACTIVE"?QDate():expected.addDays(contract.returnOffset),contract.days,rate,rate*contract.days});
            seed.bookedCents+=rate*contract.days;
        }
    }
    static std::optional<QByteArray> bundled(const QString &path,const QByteArray &gitSha){
        QFile file(path);
        if(!file.open(QIODevice::ReadOnly))return {};
        const QByteArray original=file.readAll();
        if(file.error()!=QFile::NoError)return {};
        QByteArray canonical=original;canonical.replace("\r\n","\n");
        const QByteArray blob="blob "+QByteArray::number(canonical.size())+'\0'+canonical;
        if(QCryptographicHash::hash(blob,QCryptographicHash::Sha1).toHex()!=gitSha)return {};
        return original;
    }
    static bool equivalent(const Seed &expected,const p7fiction::Repository &repo){
        const auto actual=repo.fleetRows();
        if(!repo.integrity()||!actual||actual->vehicles.size()!=expected.rows.vehicles.size()||
           actual->rentals.size()!=expected.rows.rentals.size())return false;
        QMap<QString,p7fiction::VehicleRow> vehicles;
        QMap<QString,p7fiction::RentalRow> rentals;
        for(const auto &v:actual->vehicles)vehicles.insert(v.id,v);
        for(const auto &r:actual->rentals)rentals.insert(r.id,r);
        for(const auto &v:expected.rows.vehicles){
            if(!vehicles.contains(v.id))return false;
            const auto a=vehicles.value(v.id);
            if(a.kind!=v.kind||a.brand!=v.brand||a.model!=v.model||a.spec!=v.spec||
               a.state!=v.state||a.rateCents!=v.rateCents)return false;
        }
        qint64 sum=0;
        for(const auto &r:expected.rows.rentals){
            if(!rentals.contains(r.id))return false;
            const auto a=rentals.value(r.id);
            if(a.vehicleId!=r.vehicleId||a.status!=r.status||a.start!=r.start||
               a.expected!=r.expected||a.actual!=r.actual||a.days!=r.days||
               a.dailyCents!=r.dailyCents||a.totalCents!=r.totalCents)return false;
            if(a.totalCents>std::numeric_limits<qint64>::max()-sum)return false;
            sum+=a.totalCents;
        }
        const auto lastRental=expected.rows.rentals.last().id.mid(1).toLongLong();
        return sum==expected.bookedCents&&repo.next("C")==122&&repo.next("M")==11&&repo.next("R")==lastRental+1;
    }
public:
    static QString location(const QString &parent){return QDir(parent).filePath("e2-fictional-v1");}
    // Only call from an explicitly selected fictional workspace. The fixed
    // seed is compiled into the executable, never supplied by an operator.
    static bool create(const QString &parent,QString *reason=nullptr,
                       const QString &vehicleResource=QStringLiteral(":/e2seed/portfolio/vehicles.txt"),
                       bool interruptBeforePublishForTest=false,bool includeRentalHistory=false){
        const auto fail=[&](const QString &message){if(reason)*reason=message;return false;};
        if(reason)reason->clear();
        const QFileInfo folder(parent), target(location(parent));
        if(!folder.isDir()||folder.isSymLink()||target.exists()||target.isSymLink())
            return fail("Workspace already exists or parent is unavailable.");
        const auto v=bundled(vehicleResource,"d788028c0b762e3316416677b7cc221c688b7b4c");
        const auto r=bundled(":/e2seed/demo/rentals.txt","334f6ca3c0f50b0c42644c433ed8a889f02a0bab");
        if(!v||!r)return fail("Bundled fictional seed does not match its approved identity.");
        auto seed=parseSeed(*v,*r);
        if(!seed||seed->rows.vehicles.size()!=131||seed->rows.rentals.size()!=2||
           seed->bookedCents!=230000)return fail("Fictional seed reconciliation failed.");
        if(includeRentalHistory)addRentalHistory(*seed,QDate::currentDate());
        QTemporaryDir stage(QDir(parent).filePath(".e2-stage-XXXXXX"));
        if(!stage.isValid())return fail("Cannot stage fictional database.");
        {
            QFile marker(QDir(stage.path()).filePath(".fictional-only"));
            const QByteArray bytes="P7-H GENERATED FICTIONAL ONLY\n";
            if(!marker.open(QIODevice::WriteOnly|QIODevice::NewOnly)||marker.write(bytes)!=bytes.size()||
               !marker.flush())return fail("Cannot create fictional marker.");
        }
        {
            p7fiction::Repository repo(stage.path());
            if(!repo.createNew()||!repo.importSeed(seed->rows)||!equivalent(*seed,repo))
                return fail("Database import or reconciliation failed.");
        }
        {
            p7fiction::Repository reopened(stage.path());
            if(!reopened.ready()||!equivalent(*seed,reopened))
                return fail("Staged database could not be independently reopened.");
        }
        if(interruptBeforePublishForTest) {
            stage.setAutoRemove(false); // Simulate a process interruption after verification.
            return fail("Test interruption before publication.");
        }
        // A closed, verified directory is published in the same parent.
        // QFile/QDir rename refuses an existing destination.
        if(!QDir(parent).rename(QFileInfo(stage.path()).fileName(),"e2-fictional-v1"))
            return fail("Cannot publish verified fictional workspace.");
        stage.setAutoRemove(false);
        return true;
    }
};
}
