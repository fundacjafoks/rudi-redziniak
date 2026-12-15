extends RefCounted
## Odpowiedzi mieszkańców w rozmowach z Rudim. Treść zależy od profilu i pamięci NPC.


static func get_interaction_options(memory: Dictionary) -> Array:
    var friendship := int(memory.get("friendship", 0))
    var options: Array = [
        {"id": "compliment", "label": "Powiedz coś miłego", "category": "Życzliwe", "required": 0},
        {"id": "ask_hobby", "label": "Zapytaj o zainteresowania", "category": "Przyjazne", "required": 0},
        {"id": "tell_joke", "label": "Opowiedz żart", "category": "Zabawne", "required": 0}
    ]
    if friendship >= 10:
        options.append({"id": "encourage", "label": "Dodaj otuchy", "category": "Życzliwe", "required": 10})
    if friendship >= 15:
        options.append({"id": "ask_dream", "label": "Zapytaj o marzenia", "category": "Osobiste", "required": 15})
    if friendship >= 25:
        options.append({"id": "share_story", "label": "Opowiedz coś o sobie", "category": "Osobiste", "required": 25})
    if friendship >= 35:
        options.append({"id": "ask_family", "label": "Zapytaj o rodzinę", "category": "Osobiste", "required": 35})
    if friendship >= 50:
        options.append({"id": "share_secret", "label": "Podziel się sekretem", "category": "Zaufanie", "required": 50})
    return options

static func get_response(topic: String, profile: Dictionary, memory: Dictionary, activity_label: String) -> String:
    var resident_name := str(profile.get("name", "Mieszkaniec"))
    var occupation := str(profile.get("occupation", "mieszkaniec")).to_lower()
    var personality := str(memory.get("personality", profile.get("personality", "spokojny")))
    var friendship := int(memory.get("friendship", profile.get("friendship", 0)))
    match topic:
        "name":
            return "Mam na imię " + resident_name + ". Miło mi cię poznać, Rudi!"
        "mood":
            var mood_answer: String = "Mam się dobrze, dziękuję! Teraz " + activity_label + "."
            match personality:
                "towarzyski":
                    mood_answer += " Zawsze poprawia mi się humor, gdy spotykam przyjaciół."
                "pracowity":
                    mood_answer += " Lubię mieć coś ciekawego do zrobienia."
                "ciekawski":
                    mood_answer += " Ciekawe, co przyniesie dzisiejszy dzień!"
                _:
                    mood_answer += " Cieszę się, że możemy chwilę porozmawiać."
            return mood_answer
        "job":
            var workplace := str(profile.get("workplace", "")).strip_edges()
            var job_answer: String = "Jestem " + occupation + "."
            if not workplace.is_empty():
                job_answer += " Pracuję w miejscu: " + workplace + "."
            job_answer += " To moja codzienna praca w naszej osadzie."
            return job_answer
        "story":
            var story := str(profile.get("backstory", "Lubię poznawać nowych przyjaciół i pomagać mieszkańcom."))
            if friendship >= 20:
                story += " Dobrze, że możemy już na siebie liczyć."
            return story
        "compliment":
            return "To bardzo miłe, Rudi. Takie słowa potrafią poprawić dzień!"
        "ask_hobby":
            return "W wolnym czasie lubię " + str(profile.get("hobby", "spędzać czas z sąsiadami")) + ". A ty co lubisz robić?"
        "tell_joke":
            return "Ha, ha! Tego się nie spodziewałem. Dobrze czasem pośmiać się razem."
        "encourage":
            return "Dziękuję, Rudi. Twoje wsparcie naprawdę dodaje mi sił."
        "ask_dream":
            return "Moim marzeniem jest, aby nasza osada była miejscem, w którym każdy czuje się potrzebny."
        "share_story":
            return "Dziękuję, że opowiadasz mi o sobie. Ja też coraz bardziej ci ufam."
        "ask_family":
            return "Moja rodzina jest dla mnie ważna. To od niej nauczyłem się wielu rzeczy."
        "share_secret":
            return "Skoro tak dobrze się znamy, mogę ci zaufać. Nie opowiadam tego każdemu."
        _:
            return "Miło mi z tobą porozmawiać. Może zapytasz mnie o coś jeszcze?"
