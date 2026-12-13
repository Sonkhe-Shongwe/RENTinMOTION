#include "fleet_photo_store.h"
#include <QBuffer>
#include <QElapsedTimer>
#include <QCache>
#include <QMutex>
#include <QMutexLocker>
#include <QDir>
#include <QFileInfo>
#include <QFile>
#include <QHash>
#include <QDebug>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QImageReader>
#include <QRegularExpression>
#include <QSaveFile>
#include <utility>

namespace {
thread_local bool selectionProfileActive=false;
thread_local FleetPhotoSelectionProfile selectionProfile;
class ScopedPhotoTiming {
public:
    ScopedPhotoTiming(int &calls,qint64 &elapsed)
        : m_calls(calls),m_elapsed(elapsed),m_active(selectionProfileActive) {
        if(m_active)m_timer.start();
    }
    ~ScopedPhotoTiming() {
        if(m_active) { ++m_calls; m_elapsed+=m_timer.nsecsElapsed(); }
    }
private:
    int &m_calls;
    qint64 &m_elapsed;
    bool m_active;
    QElapsedTimer m_timer;
};
bool safeId(const QString &id) {
    static const QRegularExpression pattern(QStringLiteral("^[CM][0-9]{3,8}$"));
    return pattern.match(id).hasMatch();
}
// Shared canonical production/lab catalogue; keys remain live make/model,
// never historical vehicle IDs. The historical five-record demo preserves its
// original three references, including its intentionally missing bike art.
struct ApprovedReferences {
    QHash<QString,QString> byModel;
    QHash<QString,QVariantMap> credits;
};
const ApprovedReferences &approvedReferences() {
    static const ApprovedReferences approved=[] {
        ApprovedReferences result;
        QFile catalogue(QStringLiteral(":/approved-references/spikes/cobalt_d2/catalogue.json"));
        if(!catalogue.open(QIODevice::ReadOnly))return result;
        static const QRegularExpression safePath(
            QStringLiteral("^(assets/(portfolio/)?[a-z0-9_]+[.]jpg|catalogue_acquisition/batch0[1-9]/images/[a-z0-9_]+[.]jpg)$"));
        const auto rows=QJsonDocument::fromJson(catalogue.readAll()).array();
        for(const auto &value:rows) {
            const auto row=value.toObject();
            const auto path=row.value("asset").toString();
            const auto creator=row.value("creator").toString().trimmed();
            const auto licence=row.value("licence").toString().trimmed();
            const auto source=row.value("source").toString();
            const auto licencePage=row.value("licenceUrl").toString();
            if(!safePath.match(path).hasMatch() || creator.isEmpty() || licence.isEmpty() ||
               !source.startsWith("https://commons.wikimedia.org/wiki/File:") ||
               !(licencePage.startsWith("https://creativecommons.org/") ||
                 licencePage.startsWith("http://creativecommons.org/")))continue;
            const auto resource=QStringLiteral(":/approved-references/")+path;
            result.credits.insert(resource,{{"creator",creator},{"licence",licence},
                {"sourcePage",source},{"licencePage",licencePage},
                {"sha256",row.value("sha256").toString()},
                {"modification",row.value("modification").toString()},
                {"kind",QStringLiteral("reference")}});
        }
        QFile coverage(QStringLiteral(":/approved-references/docs/design/VEHICLE_IMAGE_COVERAGE.tsv"));
        if(!coverage.open(QIODevice::ReadOnly))return result;
        for(const auto &line:QString::fromUtf8(coverage.readAll()).split('\n')) {
            const auto fields=line.trimmed().split('\t');
            if(fields.size()!=7 || !safePath.match(fields.at(5)).hasMatch())continue;
            const auto resource=QStringLiteral(":/approved-references/")+fields.at(5);
            if(!result.credits.contains(resource)||!QFile::exists(resource)) {
                qWarning()<<"Approved model reference unavailable"<<resource
                          <<"credit"<<result.credits.contains(resource)
                          <<"resource"<<QFile::exists(resource);
                continue;
            }
            result.byModel.insert(fields.at(1).trimmed().toCaseFolded()+
                QLatin1Char('|')+fields.at(2).trimmed().toCaseFolded(),resource);
        }
        if(result.byModel.size()!=70 || result.credits.size()!=70)
            qWarning()<<"Incomplete approved reference index"<<result.byModel.size()<<result.credits.size();
        return result;
    }();
    return approved;
}
QString seed(const QString &id,const QPair<QString,QString> &identity,
             bool portfolioShowcase) {
    Q_UNUSED(id);
    const QString make=identity.first.trimmed();
    const QString model=identity.second.trimmed();
    if(portfolioShowcase)
        return approvedReferences().byModel.value(
            make.toCaseFolded()+QLatin1Char('|')+model.toCaseFolded());
    if(make.compare(QStringLiteral("Toyota"),Qt::CaseInsensitive)==0 &&
       model.compare(QStringLiteral("Corolla"),Qt::CaseInsensitive)==0)
        return QStringLiteral(":/approved-references/assets/toyota_corolla.jpg");
    if(make.compare(QStringLiteral("Ford"),Qt::CaseInsensitive)==0 &&
       model.compare(QStringLiteral("Ranger"),Qt::CaseInsensitive)==0)
        return QStringLiteral(":/approved-references/assets/ford_ranger.jpg");
    if(make.compare(QStringLiteral("Hyundai"),Qt::CaseInsensitive)==0 &&
       model.compare(QStringLiteral("i20"),Qt::CaseInsensitive)==0)
        return QStringLiteral(":/approved-references/assets/hyundai_i20.jpg");
    return {};
}
QVariantMap photoAttribution(const QString &resource,bool portfolioShowcase) {
    if(portfolioShowcase)
        return approvedReferences().credits.value(resource);
    // Existing non-portfolio references retain their historical exact credits.
    static const QHash<QString,QVariantMap> credits{
        {QStringLiteral(":/approved-references/assets/toyota_corolla.jpg"),
         {{"creator",QStringLiteral("01x07x2022000")},{"licence",QStringLiteral("CC0 1.0")},
          {"sourcePage",QStringLiteral("https://commons.wikimedia.org/wiki/File:Toyota_Corolla_IMG_6391.JPG")},
          {"licencePage",QStringLiteral("https://creativecommons.org/publicdomain/zero/1.0/")},
          {"kind",QStringLiteral("reference")}}},
        {QStringLiteral(":/approved-references/assets/ford_ranger.jpg"),
         {{"creator",QStringLiteral("Hyins")},{"licence",QStringLiteral("CC0 1.0")},
          {"sourcePage",QStringLiteral("https://commons.wikimedia.org/wiki/File:2nd_Gen_2025_Ford_Ranger_T6_RA_XLT_4WD_P789_China_Front_Three_Quarter_View.jpg")},
          {"licencePage",QStringLiteral("https://creativecommons.org/publicdomain/zero/1.0/")},
          {"kind",QStringLiteral("reference")}}},
        {QStringLiteral(":/approved-references/assets/hyundai_i20.jpg"),
         {{"creator",QStringLiteral("Trop86")},{"licence",QStringLiteral("CC0 1.0")},
          {"sourcePage",QStringLiteral("https://commons.wikimedia.org/wiki/File:Hyundai_i20_133151.jpg")},
          {"licencePage",QStringLiteral("https://creativecommons.org/publicdomain/zero/1.0/")},
          {"kind",QStringLiteral("reference")}}}
    };
    return credits.value(resource);
}
// Cache decoded immutable embedded references only, never editable sidecars.
// Resolve the live model and check for overrides before calling this function.
// The resource path is the identity key, not an ID that can later be reused.
// QImage copies share storage; decoding occurs outside the lock.
QImage immutableReference(const QString &resource,const QSize &requested={}) {
    // Reserve part of the existing decoded-pixel budget for the fixed
    // inspector preview size. Full gallery images cannot evict these
    // small entries. Mutable overrides never enter either cache.
    const bool scaled=requested.isValid() && requested.width()>0 && requested.height()>0;
    const QString cacheKey=scaled
        ? resource+QStringLiteral("|%1x%2").arg(requested.width()).arg(requested.height())
        : resource;
    constexpr qsizetype inspectorBudgetKiB=8*1024;
    constexpr qsizetype generalBudgetKiB=24*1024;
    const bool inspectorPreview=scaled && requested==QSize(640,480);
    const qsizetype budgetKiB=inspectorPreview?inspectorBudgetKiB:generalBudgetKiB;
    static QMutex mutex;
    static QCache<QString,QImage> inspectorDecoded(inspectorBudgetKiB);
    static QCache<QString,QImage> generalDecoded(generalBudgetKiB);
    auto &decoded=inspectorPreview?inspectorDecoded:generalDecoded;
    {
        QMutexLocker lock(&mutex);
        if(const auto *hit=decoded.object(cacheKey)) {
            if(selectionProfileActive && inspectorPreview)++selectionProfile.previewCacheHits;
            return *hit;
        }
        if(selectionProfileActive && inspectorPreview)++selectionProfile.previewCacheMisses;
    }
    QImage image;
    if(scaled) {
        // The no-size path resolves the original without holding the lock.
        // Cache the resampled result so repeated selection avoids rescaling.
        const QImage original=immutableReference(resource);
        if(original.isNull())return {};
        image=original.scaled(requested,Qt::KeepAspectRatio,Qt::SmoothTransformation);
    } else {
        QImageReader reader(resource);
        reader.setAutoTransform(true);
        image=reader.read();
    }
    if(image.isNull())return {};
    const qsizetype costKiB=(image.sizeInBytes()+1023)/1024;
    if(costKiB>0 && costKiB<=budgetKiB) {
        QMutexLocker lock(&mutex);
        decoded.insert(cacheKey,new QImage(image),costKiB);
    }
    return image;
}
// Only app-reencoded fictional sidecars are expected on disk. Validate
// bounds from image headers before ever asking Qt to decompress the pixels.
bool safeSidecarFolder(const QString &root) {
    const QFileInfo folder(QDir(root).filePath(QStringLiteral("fleet_images")));
    return folder.isDir() && !folder.isSymLink();
}
bool safeSidecar(const QString &root,const QString &file) {
    const QFileInfo info(file);
    if(!safeSidecarFolder(root) || !info.isFile() || info.isSymLink() ||
       info.size()<=0 || info.size()>8*1024*1024)return false;
    QImageReader reader(file);
    const QSize dimensions=reader.size();
    return dimensions.isValid() && dimensions.width()<=1280 &&
           dimensions.height()<=960 && reader.canRead();
}
}

void FleetPhotoStore::beginSelectionProfile() {
    selectionProfile=FleetPhotoSelectionProfile{};
    selectionProfileActive=true;
}
FleetPhotoSelectionProfile FleetPhotoStore::endSelectionProfile() {
    selectionProfileActive=false;
    return selectionProfile;
}

FleetPhotoStore::FleetPhotoStore(const QString &fictionalRoot,QObject *parent)
    : QObject(parent),m_root(fictionalRoot) {}

void FleetPhotoStore::setVehicleIdentityLookup(IdentityLookup lookup) {
    m_vehicleIdentityLookup=std::move(lookup);
    ++m_revision;
    emit changed();
}
void FleetPhotoStore::setVehicleIdentitySnapshot(QHash<QString,QPair<QString,QString>> identities) {
    {
        QWriteLocker guard(&m_identityLock);
        m_snapshotMode=true;
        m_identitySnapshot=std::move(identities);
    }
    ++m_revision;
    emit changed();
}
QPair<QString,QString> FleetPhotoStore::identityFor(const QString &id) const {
    if(!safeId(id))return {};
    {
        QReadLocker guard(&m_identityLock);
        if(m_snapshotMode)return m_identitySnapshot.value(id);
    }
    return m_vehicleIdentityLookup?m_vehicleIdentityLookup(id):QPair<QString,QString>{};
}
bool FleetPhotoStore::hasLiveVehicle(const QString &id) const {
    const auto identity=identityFor(id);
    return !identity.first.trimmed().isEmpty() &&
           !identity.second.trimmed().isEmpty();
}
QString FleetPhotoStore::imagePath(const QString &id) const {
    return QDir(m_root).filePath(QStringLiteral("fleet_images/%1.png").arg(id));
}
QVariantMap FleetPhotoStore::photoDetails(const QString &id) const {
    const ScopedPhotoTiming timing(selectionProfile.detailsCalls,selectionProfile.detailsNs);
    const auto identity=identityFor(id);
    bool available=false;
    bool custom=false;
    QVariantMap credit;
    if(!identity.first.trimmed().isEmpty() && !identity.second.trimmed().isEmpty()) {
        const QString sidecar=imagePath(id);
        const QFileInfo info(sidecar);
        if(info.exists()) {
            // An unreadable ordinary override can still be restored; never
            // substitute a default photo for an existing invalid override.
            custom=safeSidecarFolder(m_root) && info.isFile() && !info.isSymLink();
            available=custom && safeSidecar(m_root,sidecar);
            if(available)
                credit={{"creator",QStringLiteral("Operator-selected fictional image")},
                        {"licence",QStringLiteral("Not verified")},
                        {"sourcePage",QString{}},{"licencePage",QString{}},
                        {"kind",QStringLiteral("custom")}};
        } else {
            const QString resource=seed(id,identity,m_portfolioShowcase);
            available=!resource.isEmpty() && QImageReader(resource).canRead();
            if(available)credit=photoAttribution(resource,m_portfolioShowcase);
        }
    }
    return {{"available",available},{"custom",custom},{"credit",credit}};
}
QVariantMap FleetPhotoStore::attributionFor(const QString &id) const {
    return photoDetails(id).value("credit").toMap();
}
bool FleetPhotoStore::hasPhoto(const QString &id) const {
    const ScopedPhotoTiming timing(selectionProfile.availabilityCalls,selectionProfile.availabilityNs);
    const auto identity=identityFor(id);
    if(identity.first.trimmed().isEmpty()||identity.second.trimmed().isEmpty())return false;
    const QString file=imagePath(id);
    if(QFileInfo::exists(file)) {
        // Refuse tampered sidecars before Qt allocates decoded pixels.
        return safeSidecar(m_root,file);
    }
    const auto resource=seed(id,identity,m_portfolioShowcase);
    return !resource.isEmpty() && QImageReader(resource).canRead();
}
QImage FleetPhotoStore::imageFor(const QString &id,const QSize &requested) const {
    const ScopedPhotoTiming timing(selectionProfile.imageCalls,selectionProfile.imageNs);
    const auto identity=identityFor(id);
    if(identity.first.trimmed().isEmpty()||identity.second.trimmed().isEmpty())return {};
    const QString file=imagePath(id);
    const bool local=QFileInfo::exists(file);
    if(local && !safeSidecar(m_root,file))return {};
    const QString origin=local?file:seed(id,identity,m_portfolioShowcase);
    if(origin.isEmpty())return {};
    QImage image;
    if(local) {
        // Never cache mutable sidecars: retain existing refusal/restore and
        // tamper detection, including changes outside this process.
        QImageReader reader(origin);
        reader.setAutoTransform(true);
        image=reader.read();
    } else {
        // Preserve the existing aspect-fit sizing, now cached by resource
        // and requested size. Full-photo and mutable-sidecar paths stay distinct.
        return immutableReference(origin,requested);
    }
    if(image.isNull())return {};
    if(requested.isValid() && requested.width()>0 && requested.height()>0)
        image=image.scaled(requested,Qt::KeepAspectRatio,Qt::SmoothTransformation);
    return image;
}
bool FleetPhotoStore::chooseFile(const QUrl &file) {
    m_staged=QImage{};
    m_feedback.clear();
    if(!file.isLocalFile()) {
        m_feedback=QStringLiteral("Choose a local PNG, JPEG or WebP image.");
        ++m_revision;emit changed();return false;
    }
    const QFileInfo info(file.toLocalFile());
    if(!info.isFile() || !info.isReadable() || info.isSymLink() ||
       info.size()<=0 || info.size()>12*1024*1024) {
        m_feedback=QStringLiteral("Choose a readable photo under 12 MB.");
        ++m_revision;emit changed();return false;
    }
    QImageReader reader(info.absoluteFilePath());
    reader.setAutoTransform(true);
    const auto fmt=reader.format().toLower();
    const QSize dimensions=reader.size();
    const qint64 pixels=qint64(dimensions.width())*dimensions.height();
    if((fmt!="png" && fmt!="jpeg" && fmt!="jpg" && fmt!="webp") ||
       !dimensions.isValid() || pixels<=0 || pixels>16000000) {
        m_feedback=QStringLiteral("Use a valid PNG, JPEG or WebP with at most 16 megapixels.");
        ++m_revision;emit changed();return false;
    }
    QImage raw=reader.read();
    if(raw.isNull()) {
        m_feedback=QStringLiteral("The selected photo could not be decoded.");
        ++m_revision;emit changed();return false;
    }
    m_staged=(raw.width()>1280 || raw.height()>960)
        ? raw.scaled(1280,960,Qt::KeepAspectRatio,Qt::SmoothTransformation)
        : raw;
    m_feedback=QStringLiteral("Photo ready for this fictional demo vehicle.");
    ++m_revision;emit changed();return true;
}
bool FleetPhotoStore::replaceFor(const QString &id,const QUrl &file) {
    // The fixed fictional-only session is read-only for image changes too.
    if(!m_replacementEnabled || !hasLiveVehicle(id)) {
        m_staged=QImage{};
        m_feedback=!m_replacementEnabled
            ? QStringLiteral("Photo changes are disabled in fixed fictional-only mode.")
            : QStringLiteral("Photo unchanged: invalid vehicle ID.");
        ++m_revision;emit changed();return false;
    }
    if(!chooseFile(file))return false;
    const bool saved=saveStagedFor(id);
    if(!saved) {
        // Keep the reason visible but never leak replacement staging into
        // the separate Add Vehicle preview after a rejected write.
        m_staged=QImage{};
        ++m_revision;emit changed();
    }
    return saved;
}
bool FleetPhotoStore::hasPhotoOverrideEntry(const QString &id) const {
    if(!safeId(id))return false;
    const QFileInfo info(imagePath(id));
    return info.exists()||info.isSymLink();
}
bool FleetPhotoStore::hasCustomPhoto(const QString &id) const {
    if(!hasLiveVehicle(id) || !safeSidecarFolder(m_root))return false;
    const QFileInfo info(imagePath(id));
    // An invalid on-disk image is still an override that the operator
    // needs to be able to discard without deleting the fleet vehicle.
    return info.isFile() && !info.isSymLink();
}
bool FleetPhotoStore::restoreDefaultFor(const QString &id) {
    if(!m_replacementEnabled || !hasLiveVehicle(id)) {
        m_feedback=!m_replacementEnabled
            ? QStringLiteral("Restoring images is disabled in fixed fictional-only mode.")
            : QStringLiteral("Default image unchanged: invalid vehicle ID.");
        ++m_revision;emit changed();return false;
    }
    if(!safeSidecarFolder(m_root)) {
        m_feedback=QStringLiteral("Default image unchanged: fictional photo folder is unsafe.");
        ++m_revision;emit changed();return false;
    }
    const QString file=imagePath(id);
    const QFileInfo info(file);
    if(!info.isFile() || info.isSymLink()) {
        m_feedback=QStringLiteral("Default image unchanged: no safe custom photo to remove.");
        ++m_revision;emit changed();return false;
    }
    if(!QFile::remove(file)) {
        m_feedback=QStringLiteral("Default image unchanged: custom photo could not be removed.");
        ++m_revision;emit changed();return false;
    }
    m_feedback=QStringLiteral("Default fictional vehicle image restored.");
    ++m_revision;emit changed();
    return true;
}
void FleetPhotoStore::discardStaged() {
    m_staged=QImage{};
    m_feedback.clear();
    ++m_revision;emit changed();
}
bool FleetPhotoStore::saveStagedFor(const QString &id) {
    if(m_staged.isNull())return true; // A fallback silhouette is valid.
    // Fresh GUI-thread lookup allows attachment immediately after add commit,
    // before the new model snapshot is published to asynchronous image readers.
    const auto committed=safeId(id)&&m_vehicleIdentityLookup?m_vehicleIdentityLookup(id):QPair<QString,QString>{};
    if(committed.first.trimmed().isEmpty()||committed.second.trimmed().isEmpty()) {
        m_feedback=QStringLiteral("Photo not attached: unsafe vehicle ID.");
        ++m_revision;emit changed();return false;
    }
    QByteArray png;
    QBuffer buffer(&png);
    if(!buffer.open(QIODevice::WriteOnly) || !m_staged.save(&buffer,"PNG") ||
       png.isEmpty() || png.size()>8*1024*1024) {
        m_feedback=QStringLiteral("Photo could not be prepared.");
        ++m_revision;emit changed();return false;
    }
    QDir dir(m_root);
    if(!dir.mkpath(QStringLiteral("fleet_images")) ||
       !safeSidecarFolder(m_root) || QFileInfo(imagePath(id)).isSymLink()) {
        m_feedback=QStringLiteral("Photo folder is not a safe fictional directory.");
        ++m_revision;emit changed();return false;
    }
    QSaveFile out(imagePath(id));
    if(!out.open(QIODevice::WriteOnly) || out.write(png)!=png.size() ||
       !out.commit()) {
        out.cancelWriting();
        m_feedback=QStringLiteral("Photo could not be stored; existing vehicle details remain unchanged.");
        ++m_revision;emit changed();return false;
    }
    m_staged=QImage{};
    m_feedback=QStringLiteral("Photo attached to fictional vehicle.");
    ++m_revision;emit changed();return true;
}
void FleetPhotoStore::forgetVehicle(const QString &id) {
    if(!safeId(id))return;
    if(!safeSidecarFolder(m_root))return;
    const QString path=imagePath(id);
    if(QFileInfo::exists(path) && !QFileInfo(path).isSymLink())
        QFile::remove(path);
    ++m_revision;emit changed();
}
QImage FleetPhotoProvider::requestImage(const QString &id,QSize *size,
                                         const QSize &requestedSize) {
    // Image URL query is used only to force refresh when a photo is changed.
    const QString key=id.section(QLatin1Char('?'),0,0);
    QImage result=key==QStringLiteral("__staged")
        ? m_store.stagedImage(requestedSize)
        : m_store.imageFor(key,requestedSize);
    if(size)*size=result.size();
    return result;
}
