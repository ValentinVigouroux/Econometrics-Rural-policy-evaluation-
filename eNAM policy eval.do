set more off 
clear 

cd "C:\Users\valen\Documents\MAG3\MEMOIRE\Developpement Industriel pour l'emploi des PED\Le secteur manufacturier agricole (agroindustrie)\Data\Indian price quantity market data mandi"

* Inflation entre périodes 
// 2002-03 : IPC : 60        IPC annee finale / IPC i = facteur prix i->final
// 2012-13 : IPC : 125    => IPC 2019/ 2003 = 167/60 = 2.7833
// 2018-19 : IPC : 167    => IPC 2019/ 2013 = 167/125 = 1.336
//https://donnees.banquemondiale.org/indicator/FP.CPI.TOTL?end=2019&locations=IN&start=2002
//
//ANNEE 2018-2019 //////////////////////////////////////////////////////
local path "./2019 LLS SAAS"
* Calcul des Coûts (Block 7 / Level 08) 2018-2019
//b7q7 = valeur intrants achetés   b7q6 = valeur intrant autoproduis 
foreach v in "v1l8b7" "287" {  
    use "`path'/`v'.dta", clear
    gen hhid8 = substr(HHID, 1, 8) // 8 premier caractère = HHID, dernier = visite 
    egen c_temp = rowtotal(b7q7 b7q8)
    collapse (sum) cost_`v' = c_temp, by(hhid8)
    tempfile f_`v'
    save "`f_`v''"
}

*caracteristiques ménages 
use ".\2019 LLS SAAS\visit2level2bloc3.dta", clear
gen hhid8 = substr(HHID, 1, 8)
bysort hhid8: gen hhsize19 = _N
keep if b3q8 == "11" | b3q8 == "12" // garde la personne en charge de l'exploitation 
keep hhid8 b3q4 b3q5 b3q6 hhsize19 // caractéristique de l'individu et taille ménage
destring b3q6,replace // harmoniser les niveaux d'éduc
recode b3q6 (1=0) (2=1) (3=2) (4=3) (5/6=4) (7/10=5) (11/12=6), gen(b3q6_h) //0 = pas educ 1 - Primaire incomplet,  2 - Primaire , 3 - Secondaire inférieur 4 - Secondaire (High school) 5 - Formation technique et professionnelle 6 - Enseignement supérieur 
gen edu19 = string(b3q6_h)
rename (b3q4 b3q5) (sex19 age19)
bysort hhid8 : keep if _n == 1 
tempfile fam
save "`fam'"

local path "./2019 LLS SAAS"

* Taille de la terre et Irrigation 
foreach v in "v2l4b5" "visit1level4bloc5" {  
    use "`path'/`v'.dta", clear
    gen hhid8 = substr(HHID, 1, 8)
    * On récupère les deux variables d'un coup
    collapse (sum) area_`v'=b5q3 irr_`v'=b5q13, by(hhid8) 
    tempfile a_`v'
    save "`a_`v''"
}
merge 1:1 hhid8 using "`a_v2l4b5'", keep(match) nogen

* Calcul des moyennes pour les deux variables
gen area19 = (area_visit1level4bloc5 + area_v2l4b5) / 2
gen irr19  = (irr_visit1level4bloc5 + irr_v2l4b5) / 2 // la taille de la terre varie bcp entre les deux visites. je fais une moyenne 
tempfile area
save "`area'"

* 2. Traitement des Revenus (Block 6 / Level 07) 2018-2019
//b6q22 = valeur de la production   b6q17 = valeur production vendue  *seulement sur la production agricole 
foreach v in "v1l7b6" "v2l7b6" {
    use "`path'/`v'.dta", clear
    gen hhid8 = substr(HHID, 1, 8)
    collapse (sum) sale_`v' = b6q17 prodval_`v' = b6q22 , by(hhid8) 
    tempfile r_`v'
    save "`r_`v''"
}

* Assemblage final et Géolocalisation 2018-2019
use ".\2019 LLS SAAS\visit1level3bloc4.dta", clear
gen hhid8 = substr(HHID, 1, 8)
keep if b4q4 == "1" // on ne garde que les ménages dont "crop production" est l'activité principale  ET auto entrepreneurs    les salariés et éleveurs notamment sont exclus 
* Merges en série
foreach f in "`fam'" "`area'" "`f_v1l8b7'" "`f_287'" "`r_v1l7b6'" "`r_v2l7b6'" {
    merge 1:1 hhid8 using "`f'", keep(match) nogen
}
* Calculs finaux 2018-2019
gen C_intrant19 = cost_v1l8b7 + cost_287
gen sale19 = sale_v1l7b6 + sale_v2l7b6 
gen prodval19 = prodval_v1l7b6 + prodval_v2l7b6       
gen Rev_mon19 = sale19 - C_intrant19
gen Rev_th19 = prodval19 - C_intrant19
rename sale_v1l7b6 kharif19
rename sale_v2l7b6 rabi19
* Noms des États 2018-2019
destring State, replace
#delimit ;
label define st_lab ///
    1 "Jammu & Kashmir" 2 "Himachal Pradesh" 3 "Punjab" 4 "Chandigarh" ///
    5 "Uttarakhand" 6 "Haryana" 7 "Delhi" 8 "Rajasthan" 9 "Uttar Pradesh" ///
    10 "Bihar" 11 "Sikkim" 12 "Arunachal Pradesh" 13 "Nagaland" ///
    14 "Manipur" 15 "Mizoram" 16 "Tripura" 17 "Meghalaya" 18 "Assam" ///
    19 "West Bengal" 20 "Jharkhand" 21 "Odisha" 22 "Chhattisgarh" ///
    23 "Madhya Pradesh" 24 "Gujarat" 25 "Daman & Diu" 26 "Dadra & Nagar Haveli" ///
    27 "Maharashtra" 28 "Andhra Pradesh" 29 "Karnataka" 30 "Goa" ///
    31 "Lakshadweep" 32 "Kerala" 33 "Tamil Nadu" 34 "Puducherry" ///
    35 "Andaman & Nicobar" 36 "Telangana" 37 "Ladakh", modify ;
#delimit cr
label values State st_lab
// Traitement 1 
// Intensité = nombre mandi intégrés / nombre total mandi  
rename State State19
gen Weight_SC19 = MLT/200 // calcul des poids de ménages  => sur une base annuelle = MLT/200
reshape long C_intrant sale sex age edu hhsize irr prodval area Rev_mon Rev_th State Weight_SC kharif rabi, i(hhid8) j(year)
keep hhid8 year area C_intrant sex age edu hhsize irr sale prodval Rev_mon Rev_th State Weight_SC kharif rabi
save "Data19.dta", replace



//ANNEE 2012/2013      ///////////////////////////////////////////////////
local path "./2013 LLS SAAS"
* Coûts 2013 (Block 7 / Level 08)
foreach v in "1b6" "2b6" {  
    use "`path'/`v'.dta", clear
    collapse (sum) cost_`v' = b6_q8, by(HHID)  // dans cette enquête le HHID est déjà bien construit donc pas besoin de le transformer
    tempfile f_`v'
    save "`f_`v''"
}

*caracteristiques ménages 
use ".\2013 LLS SAAS\v1l3b4.dta", clear
rename HH_ID HHID 
tostring HHID, replace  
bysort HHID: gen hhsize13 = _N
keep if HHD_oper_hold == 1 // garde la personne en charge de l'exploitation "main operational holder"
keep HHID sex age gen_edu hhsize13 // caractéristique de l'individu et taille ménage
destring gen_edu, replace 
destring age, replace 
recode gen_edu (1=0) (2/5=1) (6=2) (7=3) (8 10=4) (11=5) (12/13=6), gen(gen_edu13) //0 = pas educ 1 - Primaire incomplet,  2 - Primaire , 3 - Secondaire inférieur 4 - Secondaire (High school) 5 - Formation technique et professionnelle 6 - Enseignement supérieur 
gen edu13 = string(gen_edu13)
gen sex13 = "" 
replace sex13 = "1" if sex == 1
replace sex13 = "2" if sex == 2
drop sex
rename age age13
bysort HHID : keep if _n == 1 
tempfile fam
save "`fam'"

* Taille de la terre et Irrigation 
use ".\2013 LLS SAAS\2b5a1.dta", clear
collapse (sum) irr13 = b5a_q5, by(HHID)
tempfile irr
save "`irr'"
use ".\2013 LLS SAAS\2b5a2.dta", clear
collapse (sum) area_2b5a2 = b5a_q13, by(HHID)
tempfile a_2b5a2
save "`a_2b5a2'"
use ".\2013 LLS SAAS\v1l4b5.dta", clear
rename HH_ID HHID 
tostring HHID, replace  
destring area_land, replace 
collapse (sum) area_v1l4b5 = area_land, by(HHID)
merge 1:1 HHID using "`a_2b5a2'", keep(match) nogen
merge 1:1 HHID using "`irr'", keep(match) nogen
gen area13 = (area_2b5a2 + area_v1l4b5) / 2
tempfile area
save "`area'"

* 2. Revenus 2012-13 (Block 6 / Level 07)
//b5a_q18 = valeur de la production (5a2)   b5b_q19 = valeur production vendue (5b2)
foreach v in "1b5a2" "2b5a2" "1b5b2" "2b5b2"{
    use "`path'/`v'.dta", clear
	if strpos("`v'", "5a2") {  // récupération des données selon le fichier : si c'est 5a2 on récupère x si c'est 5b1 on récupère y ... 
			collapse (sum) prodval_`v' = b5a_q18 , by(HHID)
		}
		else if strpos("`v'", "5b2") {
			collapse (sum) sale_`v' = b5b_q19 , by(HHID)
		}
    tempfile r_`v'
    save "`r_`v''"
}

* Filtration ménages agriculteurs 2012-13 
use ".\2013 LLS SAAS\1b3.dta", clear
keep if b3_q16_2 == "1"  // activité principale = "cultivation" (agriculteur) 
bysort HHID : keep if _n == 1 
keep HHID b3_q16_2
tempfile s_1b3
save "`s_1b3'"
use ".\2013 LLS SAAS\1b4.dta", clear
bysort HHID : egen garder = max( b4q9 == "11" |  b4q9 == "12") //  au moins 1 membre du ménage a pour activité principale = "autoentrepreneur" ou "employeur"  sinon ce sont uniquement des salariés ou autre .
keep if garder == 1  
bysort HHID : keep if _n == 1 // une seule valeur par ménage 
* Geolocalisation et Assemblage final 2012-13
* Merges en série 2012-13
foreach f in "`fam'" "`area'" "`s_1b3'" "`f_1b6'" "`f_2b6'" "`r_1b5a2'" "`r_2b5a2'" "`r_1b5b2'" "`r_2b5b2'"{
    merge 1:1 HHID using "`f'", keep(match) nogen
}
// inflation 13->19 (voir calcul IPC en haut)
foreach v in cost_1b6 cost_2b6 sale_1b5b2 sale_2b5b2 prodval_1b5a2 prodval_2b5a2 {
    replace `v' = `v'*1.336
}
* Calculs finaux 2012-13 
gen C_intrant13 = cost_1b6 + cost_2b6
gen sale13 = sale_1b5b2 + sale_2b5b2
gen prodval13 = prodval_1b5a2 + prodval_2b5a2     
gen Rev_mon13 = sale13 - C_intrant13
gen Rev_th13 = prodval13 - C_intrant13
rename sale_1b5b2 kharif13
rename sale_2b5b2 rabi13
* Noms des États 2012-13
destring State, replace
#delimit ;
label define st_lab ///
    1 "Jammu & Kashmir" 2 "Himachal Pradesh" 3 "Punjab" 4 "Chandigarh" ///
    5 "Uttarakhand" 6 "Haryana" 7 "Delhi" 8 "Rajasthan" 9 "Uttar Pradesh" ///
    10 "Bihar" 11 "Sikkim" 12 "Arunachal Pradesh" 13 "Nagaland" ///
    14 "Manipur" 15 "Mizoram" 16 "Tripura" 17 "Meghalaya" 18 "Assam" ///
    19 "West Bengal" 20 "Jharkhand" 21 "Odisha" 22 "Chhattisgarh" ///
    23 "Madhya Pradesh" 24 "Gujarat" 25 "Daman & Diu" ///
    27 "Maharashtra" 28 "Andhra Pradesh" 29 "Karnataka" 30 "Goa" ///
    31 "Lakshadweep" 32 "Kerala" 33 "Tamil Nadu" 34 "Puducherry" ///
    35 "Andaman & Nicobar" 36 "Telangana", modify ;
#delimit cr
label values State st_lab
rename State State13
rename Weight_SC Weight_SC13
rename HHID hhid8
reshape long C_intrant area sex age edu hhsize irr sale kharif rabi prodval Rev_mon Rev_th State Weight_SC, i(hhid8) j(year)
keep hhid8 year C_intrant area irr sex age edu hhsize kharif rabi sale prodval Rev_mon Rev_th State Weight_SC
append using "Data19.dta" // merge 2013 2019 
recode State ///
    (1=0.08) (2=0.339286) (3=0.043678) (4=1) (5=0.238806) ///
    (6=0.192171) (8=0.055066) (9=0.160514) (19=0.035789) (20=0.1) ///
    (21=0.022936) (22=0.074866) (23=0.106422) (24=0.1975) (27=0.066519) ///
    (28=0.115183) (29=0.315789) (33=0.081272) (34=0.25) (36=0.180769) ///
    (else=0), gen(intensity)

// Nettoyage de données 
// Je supprime les Etats qui ont moins de 20 observations ce sont des etats petits / non agricoles qui biaisent nos données (voir Annexe)
drop if inlist(State, 4, 7, 25, 30, 31, 34, 35, 26)

gen post = (year == 19) // Date de traitement 

eststo r1: reg Rev_mon i.post c.intensity##i.post i.State [pweight = Weight_SC], vce(cluster State)

eststo r2: reg Rev_mon i.post c.intensity##i.post i.State area irr [pweight = Weight_SC], vce(cluster State)

eststo r3: reg Rev_th i.post c.intensity##i.post i.State area irr [pweight = Weight_SC], vce(cluster State)

esttab r1 r2 r3 using "resultats_eNAM.tex", replace ///
    label b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(1.post intensity 1.post#c.intensity area irr _cons) ///
    order(1.post intensity 1.post#c.intensity area irr _cons) ///
    coeflabels(1.post "Post = 1" ///
               intensity "Intensity" ///
               1.post#c.intensity "Post * Intensity" ///
               area "taille exploitation (ha)" ///
               irr "surface irriguée (ha)" ///
               _cons "Constante") ///
    scalars("N Observations" "r2 R-squared") ///
    indicate("Effets Fixes État = *.State") ///
    mtitle("Modèle de base" "Avec contrôles" "Revenu théorique") ///
    addnotes("Erreurs standards robustes clusterisées au niveau de l'État." ///
             "Estimations pondérées par les poids de sondage." ///
             "Échantillon basé sur environ 9 950 UPS (FSUs) au niveau national." "le modèle Revenu théorique comprend des contrôles" )


// Test de Balance 
// je compare directement les années 13 et 19  13 = controle  19 = traitement avec intensité différente , les deux échantillons sont indépendants

tab edu, gen(ed_level) // variables binaires par niveaux 
//tab State, gen(State_d)  

estpost ttest area irr age hhsize ed_level1 ed_level2 ed_level3 ed_level4 ed_level5 ed_level6 ed_level7, by(year)

esttab . using "balance1.tex", replace ///
    label ///
    cells("mu_1(fmt(3)) mu_2(fmt(3)) b(star fmt(3) label(Diff.))") ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    nonumber ///
    booktabs ///
    collabels("Moyenne 2013" "Moyenne 2019" "Différence") ///
    coeflabels(area "Taille exploitation (ha)" ///
               irr "Surface irriguée (ha)" ///
               age "Âge du chef de ménage" ///
               hhsize "Taille du ménage" ///
               ed_level1 "Pas d'éducation" ///
               ed_level2 "Primaire incomplet" ///
               ed_level3 "Primaire" ///
               ed_level4 "Secondaire inférieur" ///
               ed_level5 "Secondaire (High school)" ///
               ed_level6 "Formation technique et professionnelle" ///
               ed_level7 "Enseignement supérieur") ///
    refcat(ed_level1 "\rule{0pt}{3ex}\textbf{Niveau d'éducation :}", label("")) ///
    note("Note: Les différences constituent des t-tests")

* PSM 
// on va tenter de corriger le biais de notre échantillon 
// ssc install psmatch2   package à installer 

probit post age hhsize area i.State ed_level*
//area age hhsize ed_level* i.State irr
cap drop PSCORE
predict PSCORE, pr

* Support commun
twoway (kdensity PSCORE if post==0) (kdensity PSCORE if post==1, lp(dash)), ///
    legend(label(1 "2013") label(2 "2019")) ///
    xtitle("Score de Propension") title("Le Support commun")
// Matching :
// Nous disposons d'un échantillon importa0nt mais limité au niveau Etat (<100 observations parfois) Jutilise le 5NN pour augmenter la puissance avec des bornes de 0.05 de pscore
psmatch2 post age hhsize area i.State ed_level*, outcome(Rev_mon) common neighbor(5) caliper (0.01)

tabstat age hhsize area ed_level* [aw=_weight], by(post) stat(mean sd)
	 
eststo r_psm: reg Rev_mon i.post##c.intensity area irr i.State [pweight = _weight] if _support == 1, vce(cluster State)

esttab r_psm using "resultat_psm.tex", replace ///
    label b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(1.post intensity 1.post#c.intensity area irr _cons) /// 
    order(1.post intensity 1.post#c.intensity area irr _cons) ///
    coeflabels(1.post "Post = 1" ///
               intensity "Intensity" ///
               1.post#c.intensity "Post * Intensity" ///
               area "Taille exploitation (ha)" ///
               irr "Surface irriguée (ha)" ///
               _cons "Constante") ///
    scalars("N Observations" "r2 R-squared") ///
    indicate("Effets Fixes État = *.State") ///
    addnotes("Note : Estimation sur l'échantillon du support commun après PSM." ///
             "Les observations sont pondérées par les poids de matching (_weight).")
			 
// mean Rev_mon [pweight=Weight_SC] if year == 13, over(State)
// graph bar (mean) irr [pweight=Weight_SC], ///
//     over(year) ///
//     over(State, label(angle(45) labsize(tiny))) ///
//     asyvars ///  <-- C'est cette option qui active les couleurs
//     bar(1, color(navy)) bar(2, color(orange)) ///
//     ytitle("Revenu monétaire moyen") ///
//     legend(order(1 "2013" 2 "2019") title("Année")) ///
//     title("Évolution du revenu moyen par État")