# Ameen VPN (آمن VPN)

تطبيق أندرويد بسيط وسريع وآمن مبني على **OpenVPN 2.7** (مع **OpenSSL 3.5** ودعم صفحات الذاكرة `16 KB`).

A simple, fast, and secure OpenVPN client for Android built with Flutter and `openvpn_flutter` (`OpenVPN 2.7`, `OpenSSL 3.5`, 16 KB page-size ready).

## الجديد في الإصدار `v1.1.0`
- **جلب تلقائي لخوادم [VPN Gate](https://www.vpngate.net/)**: قائمة حية مع علم الدولة، الاسم، `IP`، السرعة (`Mbps`)، البنج (`ms`)، عدد المستخدمين، البحث، الفلترة بالدولة، والترتيب (`الأسرع` / `الأقل بنج` / `الأفضل`)، مع السحب للتحديث واختيار أسرع سيرفر تلقائياً.
- **شريط سفلي مبسّط (3 تبويبات)**: `السيرفرات` | `الاتصال` | `الإعدادات`.
- **نقل السجل (`Logs`) داخل الإعدادات** مع تحديث فوري وبحث وفلترة.
- **اختيار اللغة تلقائياً حسب لغة الجهاز** (`تلقائي` / `العربية` / `English`).

## المزايا الأساسية | Core Features
- **استيراد `.ovpn` أو لصقه يدوياً** ضمن تبويب **ملفاتي (`.ovpn`)** مع حفظ مشفّر محلياً (**AES-GCM + RSA-OAEP** عبر Android Keystore).
- **تقسيم الأنفاق (Split Tunneling)**: تمرير كل التطبيقات، أو استثناء تطبيقات محددة، أو السماح لتطبيقات محددة فقط.
- **Always-on VPN و Kill Switch**: وصول سريع لإعدادات VPN في نظام أندرويد.
- **مؤقت فصل تلقائي**: يعمل على مستوى خدمة النظام حتى عند إغلاق التطبيق.
- **خصوصية محلية**: بدون إعلانات أو تتبّع (`allowBackup="false"`, `usesCleartextTraffic="false"`).

## التحميل والتثبيت | Download & Install
- **v1.1.0 المباشر:** https://raw.githubusercontent.com/padeelalzazay/ameen-vpn/apk-download/Ameen-VPN-v1.1.0.apk
- **SHA-256:** `16a55d0a7d47bd081ff639db7b37441a060377d38cc90778a884efc7b99a59cd`

> ملاحظة: خوادم VPN Gate عامة يديرها متطوعون — مناسبة للتصفح العام والتجربة، وتجنّب تمرير بيانات بنكية أو حساسة عبرها.
>
> **License note:** This app depends on [`openvpn_flutter`](https://pub.dev/packages/openvpn_flutter) (GPL-3.0).
