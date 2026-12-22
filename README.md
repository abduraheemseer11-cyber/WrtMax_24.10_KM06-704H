## شجرة المشروع

```
.github/workflows/build.yml      بناء GitHub Actions
scripts/build.sh                 تنزيل ImageBuilder والبناء
files/etc/uci-defaults/99-wrtmax-setup
files/etc/init.d/wrtmax-wifi     يكمل إعداد الواي فاي إن تأخر اكتشاف الراديو
files/usr/libexec/wrtmax-brand   هوية WrtMax على Argon
files/usr/libexec/wrtmax-wireless
files/www/luci-static/           الشعار والأيقونات و CSS
package/luci-app-quicksetup/
  Makefile                       (للبناء من المصدر)
  root/usr/share/luci/menu.d/luci-app-quicksetup.json
  root/usr/share/rpcd/acl.d/luci-app-quicksetup.json
  root/usr/libexec/rpcd/luci.quicksetup
  htdocs/luci-static/resources/view/quicksetup/index.js
branding/                        الشعار الأصلي وسكربت توليد الأيقونات
```

## بعد التثبيت

الواجهة: `http://192.168.1.20` — المستخدم `root` بدون كلمة مرور. **عيّن كلمة مرور فورًا.**
ضع جهازك على عنوان ثابت مثل `192.168.1.10/24` لأن DHCP معطّل.

## سلوكيات يجب أن تعرفها

- **SSH (dropbear) معطّل** لأنك طلبت المنفذ 80 فقط. للإنقاذ استعمل وضع failsafe،
  أو فعّله من System → Startup ثم أضف قاعدة للمنفذ 22.
- **الشبكات مفتوحة بلا كلمة مرور** كما طلبت: أي شخص قريب يستطيع الاتصال وفتح الواجهة.
- **dnsmasq و odhcpd معطّلان.** لا توجد بوابة أو DNS للراوتر نفسه؛ أضفهما من
  Network → Interfaces → lan إن احتجت إنترنت (NTP, apk/opkg).
- **HTTPS معطّل.** لتفعيله: Services → uHTTPd → HTTPS listeners ← `0.0.0.0:443`.
- **watchcat بلا قواعد**، لأن قاعدته الافتراضية تعيد التشغيل كل 6 ساعات عند انقطاع الإنترنت.
- **السويتش** يعمل بدون تقسيم VLAN (`enable_vlan=0`) ليمرّر الإطارات الموسومة إلى `br-lan.<VID>`.
- **بعد Add VLAN** ينتقل الواي فاي إلى VLAN بلا عنوان IP، فلن تصل إلى الراوتر عبر الواي فاي.
  أدره من منفذ السلك. و`Save & Apply` العادي يسترجع الإعدادات السابقة خلال 90 ثانية
  إن لم يتأكد المتصفح من الاتصال؛ استعمل `Apply unchecked` إن كنت متصلًا عبر الواي فاي.
- **قدرة الإرسال** متروكة على الافتراضي، وهو الحد الأقصى المسموح لرمز الدولة CA.
- **وضع Client** يتصل بشبكة مفتوحة فقط (لا يوجد حقل كلمة مرور في الصفحة المطلوبة).

## حالة الاختبار

فُحصت صياغة السكربتات وجُرّبت محليًا بأوامر uci وهمية. **لم تُبنَ الصورة ولم تُختبر على جهاز.**
