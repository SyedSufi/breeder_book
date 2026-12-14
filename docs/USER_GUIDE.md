# BirdsRecord - User Guide and Test Checklist

Yeh guide un breeders ke liye hai jo BirdsRecord ko pehli baar try aur test kar rahe hain.
Aap ko koi technical knowledge nahi chahiye. Apna data aap ke phone mein rehta hai, internet ki zaroorat nahi.

---

## 1. Install karna

1. Developer se `app-release.apk` file lein (WhatsApp, Drive ya USB se).
2. File par tap karein. Agar phone "Install unknown apps" poochay to **Allow** karein.
3. **Install** dabayein, phir **Open**.

App ka naam **BirdsRecord** hai. Pehli baar kholne par ek chhota splash dikhta hai, phir **Birds** tab khulta hai.

> Tip: phone ki theme (Light/Dark) app khud follow karti hai. Badalna ho to **Backup** tab -> Appearance.

---

## 2. App ka layout

Neeche teen tabs hain:

| Tab | Kya hai |
|---|---|
| **Birds** | Aap ke tamam parinday, search, filter, sort |
| **Pairs** | Breeding pairs, rounds, eggs, chicks |
| **Backup** | Backup/restore, theme, optional account, species aur mutations |

---

## 3. Parinda add karna (Birds tab)

1. **Birds** tab -> neeche **Add bird**.
2. Form bharen:
   - **Photo** (optional): *Take photo* ya *Choose from gallery*.
   - **Ring number** (zaroori): jaise `BG-101`.
   - **Ring year**: default is saal ka hota hai.
   - **Species** (zaroori): list se chunein. Na milay to **Add new species**.
   - **Mutation** (optional): *None / not sure* ya list se. Naya ho to **Add new mutation**.
   - **Gender**: Male / Female / Unknown.
   - **Hatch date**: nikalne ki tareekh (isi se age banti hai).
   - **Parents**: *Father* / *Mother* chunein. Agar walid-walida app mein nahi hain to **Enter parent ring manually** se sirf ring number likh den.
   - **Status**: Active / Breeding / Sold / Dead.
   - **Cage** aur **Notes**: optional.
3. **Save bird** dabayein.

Save hone par us parinde ka page khulta hai aur upar likha aata hai *"Bird saved on this device."*

### Agar same ring pehle se ho
Same ring + same saal par ek sheet aati hai: **This ring and year already exist**.
- **Review existing bird** - purana parinda dekhein.
- **Save anyway** - phir bhi naya save karein (hard block nahi hai).
- **Edit my entry** - wapas form mein jaa kar badlein.

### Parinda dekhna / badalna
- List mein kisi parinde par tap karein -> **Bird details**: age, cage, offspring, hatch date, parents, pedigree (3 nasal tak), offspring list, notes.
- **Edit bird** se badlein. **Delete bird** se hataein (confirm sheet aati hai).
- Pedigree mein kisi registered parinde par tap karne se uska page khulta hai.

### Search, Filter, Sort
- Upar search box: ring, species, mutation ya cage likh kar dhundein.
- **Filter**: status, gender, species.
- **Sort**: Ring number, Ring year, Hatch date / age, Species, Recently added. Direction bhi badal sakte hain.

---

## 4. Pair banana aur eggs track karna (Pairs tab)

### Naya pair
1. **Pairs** -> **New pair**.
2. Male aur female chunein (alag page khulta hai; search aur species/status chips se dhoondh sakte hain). **Use selected bird** dabayein.
3. Cage, pairing date, notes (optional) -> **Save pair**.

### Round (ek breeding round)
1. Pair kholein -> **New round** -> **Start round**. Round ka naam `R-01`, `R-02`... hota hai.
2. Round card par:
   - **Open round**: us round ke saare eggs dekhein.
   - **Add egg**: naya egg (lay date default aaj ki; expected hatch khud ban jati hai species ke incubation days se).

### Egg ki status
Egg par tap karein -> sheet khulti hai:
- **Mark fertile / Mark infertile / Mark failed**
- **Hatched, add chick**: chicks ka form pehle se bhara aata hai (parents, cage, hatch date). Ring number likh kar **Save chick and mark hatched** dabayein. Phir *Chick saved* page aata hai aur egg khud us chick se jur jata hai.
- **Hatched without bird record**: sirf egg ko hatched mark karna, bird nahi banana.
- **Reset status**, **Change lay date**, **Open linked chick**, **Delete egg**.

> Agar chick form band kar den ("Cancel") to egg waisa hi rehta hai, kuch nahi badalta.

### Pair ke numbers
Pair details par ye dikhta hai: total eggs, fertile, infertile, hatched, fertility %, hatch rate %. Agar koi egg 3 din ke andar nikalne wala ho to peela notice aata hai: **Hatching soon**.

### Pair khatam karna
**End pair** (jab dono alag kar diye jayen). Dobara shuru karna ho to **Reactivate pair**. **Delete pair** se pura pair aur uske rounds hat jate hain.

---

## 5. Species aur mutations

**Backup** tab -> **Species and mutations**.
- Ek species khuli hoti hai, baaki list mein hain; tap karke kholein.
- **Add mutation**, mutation ke saamne dustbin se hataein (agar koi parinda use kar raha ho to nahi hatega, aur "Used by BG-101..." likha hota hai).
- **Edit incubation days**: 5 se 60 din. Isse expected hatch date badal jati hai.
- **Add species** (neeche ka button): naam aur incubation days (zaroori).
- **Delete species** sirf tab hota hai jab koi parinda us species ka na ho.

---

## 6. Backup aur Restore (sab se zaroori)

**Phone kho jaye ya kharab ho to data sirf backup se wapas aata hai.** Haftay mein ek baar zaroor karein.

### Backup banana
1. **Backup** tab -> **Export backup**.
2. **Prepare backup** -> thori der progress bar -> **Share / Save to Files**.
3. Apne aap ko WhatsApp par, Drive par, ya Files mein save kar len. File `.zip` hoti hai (is mein photos bhi hoti hain).

### Restore (naye phone par ya data wapas lene ke liye)
1. **Backup** tab -> **Restore backup**.
2. **Choose backup file** -> apni `.zip` file chunein.
3. App file check karti hai aur dikhati hai: kitne birds, pairs, eggs.
4. **Replace all and restore** dabayein.

> **Khabardar:** Restore mojooda saara data **badal** deta hai, merge nahi karta. Pehle **Export current data first** se mojooda data ka backup le len.

Pehle ke purane backups (JSON) bhi restore ho jate hain.

---

## 7. Optional cheezein

- **Appearance** (Backup tab): System / Light / Dark.
- **Account** (Backup tab): sign-in sirf optional hai. Bina account ke poori app chalti hai. Account bana kar cloud backup ka option milta hai.
- **Offline**: agar internet na ho to Birds par ek chhota notice aata hai. Isse koi kaam nahi rukta.

---

## 8. Test checklist (bug dhoondne ke liye)

Har step ke baad dekhein ke kuch toota to nahi. Jo kaam na kare wo neeche "Bug kaise batayein" ke mutabiq bhej den.

**A. Pehli baar**
- [ ] App khuli, splash dikha, Birds tab aaya.
- [ ] Species list mein starter species (Budgerigar, Lovebird, Cockatiel wagera) maujood hain.

**B. Birds**
- [ ] 1 parinda photo ke saath add kiya, app band kar ke dobara kholi -> data aur photo maujood.
- [ ] Ring number khali chhor kar Save kiya -> error aaya, kuch save nahi hua.
- [ ] Same ring + saal dobara dala -> "already exist" sheet aayi; **Edit my entry** ne kuch save nahi kiya.
- [ ] Father aur mother chun kar chick add kiya -> pedigree mein parents dikhe.
- [ ] Walid-walida app mein na hon to manual ring likha -> pedigree mein "Not in list".
- [ ] Search, Filter, Sort sahi chale.
- [ ] 20 se zyada birds add karne par list smooth rahi.

**C. Pairs**
- [ ] Pair banaya, round shuru kiya, 2-3 eggs add kiye.
- [ ] Ek egg *fertile*, ek *infertile* mark kiya -> Pair details ke numbers badle.
- [ ] **Hatched, add chick** -> form pehle se bhara tha, save par chick bana aur egg jur gaya.
- [ ] Chick form **Cancel** kiya -> egg ki status nahi badli.
- [ ] Chick ko delete kiya -> app ne sahi page par wapas bheja (atki nahi).
- [ ] Round delete kiya -> sirf Pair details par wapas aaye.
- [ ] **End pair** phir **Reactivate pair** kaam kiya.

**D. Backup**
- [ ] **Export backup** -> file ban kar share ho gayi.
- [ ] (Alag phone ya app clear kar ke) **Restore backup** -> birds, pairs, eggs aur photos sab wapas aaye.
- [ ] Galat file (jaise koi PDF) restore karne ki koshish -> sahi error aaya, data safe raha.

**E. Display**
- [ ] Light aur Dark dono mein sab text padha ja raha hai.
- [ ] Phone ko seedha rakha (portrait) - app sirf portrait mein chalti hai.

---

## 9. Bug kaise batayein

Jab kuch galat ho to ye likh kar bhejein:
1. Kis screen par the (jaise "Pair details").
2. Kya dabaya.
3. Kya hona chahiye tha aur kya hua.
4. Screenshot (agar ho sake).
5. Phone ka model aur Android version.

---

## 10. Abhi jo cheezein nahi hain

- Urdu / Roman Urdu mein app (aane wala hai).
- Hatch ki reminder notification.
- Pedigree ka PDF ya image share karna.
- CSV se data import.
- Genetics calculator.

Yeh sab baad ke phases mein aayengi. Agar aap ko inmein se koi sab se zyada chahiye to batayein.
