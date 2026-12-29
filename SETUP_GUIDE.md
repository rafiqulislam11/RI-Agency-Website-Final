# RI Creative Agency — Go-Live Setup Guide

এই ফোল্ডারে থাকা ৪টি ফাইল দিয়েই পুরো ওয়েবসাইট ও স্টুডেন্ট পোর্টাল লাইভ করতে পারবেন।

## ফাইল তালিকা
- `ri_creative_agency_portal.html` — সম্পূর্ণ রেসপন্সিভ ওয়েবসাইট ও স্টুডেন্ট পোর্টাল (বাংলা + English)
- `Colorful Circular Nature Profile Portrait.jpeg` — মেন্টর Rafiqul Islam-এর পোর্ট্রেট
- `supabase_setup.sql` — লাইভ ডাটাবেস, প্রগ্রেস সিঙ্ক ও অ্যাডমিন সিকিউরিটি (RLS) স্ক্রিপ্ট
- `SETUP_GUIDE.md` — এই গাইড

---

## ১. Supabase লাইভ ব্যাকএন্ড চালু করা (ফ্রি)
1. [supabase.com](https://supabase.com) এ ফ্রি অ্যাকাউন্ট খুলে নতুন একটি Project তৈরি করুন।
2. বাম মেনু থেকে **SQL Editor → New Query** খুলে `supabase_setup.sql` ফাইলের পুরো কোড পেস্ট করে **Run** করুন।
3. **Settings → API** থেকে নিচের ২টি মান কপি করুন (কখনোই `service_role` key ব্যবহার করবেন না — শুধু `anon public` key দিন):
   - **Project URL**
   - **anon public key**
4. `ri_creative_agency_portal.html` ফাইলের `SUPABASE_URL` ও `SUPABASE_ANON_KEY` লাইনে বসিয়ে সেভ করুন।
   - সাথে সাথেই **Demo Mode** বন্ধ হয়ে রিয়েল লগইন, ইমেইল কনফার্মেশন ও ডাটাবেস চালু হয়ে যাবে।

## ২. নিজেকে Admin বানানো
1. লাইভ ওয়েবসাইটে নিজের ইমেইল (`rafiqulislam.globalwork@gmail.com`) দিয়ে সাইন-আপ করে ইমেইল কনফার্ম করুন।
2. Supabase **SQL Editor**-এ এই লাইনটি চালান:
```sql
update public.profiles
set is_admin = true, status = 'approved'
where email = 'rafiqulislam.globalwork@gmail.com';
```
3. এরপর ওয়েবসাইটে লগইন করলেই ড্যাশবোর্ডে **অ্যাডমিন প্যানেল** বাটন চলে আসবে — সেখান থেকেই সরাসরি শিক্ষার্থীদের আবেদন **Approve / Pending / Reject** করতে পারবেন!

## ৩. ফ্রি হোস্টিংয়ে পাবলিশ করা
- **Netlify Drop (সবচেয়ে সহজ):** `netlify.com/drop` এ গিয়ে এই পুরো ফোল্ডারটি ড্র্যাগ-অ্যান্ড-ড্রপ করলেই সাথে সাথে লাইভ লিংক পাবেন। (অবশ্যই `.jpeg` ছবি ও `.html` ফাইল একই ফোল্ডারে রাখবেন।)
- **Vercel / GitHub Pages:** ফোল্ডারের ফাইলগুলো একটি রিপোজিটরিতে আপলোড করে `ri_creative_agency_portal.html` কে `index.html` নামে রিনেম করলেই রুট ডোমেইনে ওপেন হবে।
- **Custom Domain + Share Preview:** হোস্ট করার পর Facebook/WhatsApp প্রিভিউর জন্য `<head>`-এ একটি `<meta property="og:image" content="https://YOUR-DOMAIN/banner.jpg">` যোগ করতে পারেন।
