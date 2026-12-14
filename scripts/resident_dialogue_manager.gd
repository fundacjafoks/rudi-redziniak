extends RefCounted
## Odpowiedzi mieszkańców w rozmowach z Rudim. Treść zależy od profilu i pamięci NPC.

static func get_response(topic: String, profile: Dictionary, memory: Dictionary, activity_label: String) -> String:
    var resident_name := str(profile.get("name", "Mieszkaniec"))
    var occupation := str(profile.get("occupation", "mieszkaniec")).to_lower()
    var personality := str(memory.get("personality", profile.get("personality", "spokojny")))
    var friendship := int(memory.get("friendship", profile.get("friendship", 0)))
    match topic:
        "name":
            return "Mam na imię " + resident_name + ". Miło mi cię poznać, Rudi!"
        "mood":
            var answer := "Mam się dobrze, dziękuję! Teraz " + activity_label + "."
            match personality:
                "towarzyski":
                    answer += " Zawsze poprawia mi się humor, gdy spotykam przyjaciół."
                "pracowity":
                    answer += " Lubię mieć coś ciekawego do zrobienia."
                "ciekawski":
                    answer += " Ciekawe, co przyniesie dzisiejszy dzień!"
                _:
                    answer += " Cieszę się, że możemy chwilę porozmawiać."
            return answer
        "job":
            var workplace := str(profile.get("workplace", "")).strip_edges()
            var answer := "Jestem " + occupation + "."
            if not workplace.is_empty():
                answer += " Pracuję w miejscu: " + workplace + "."
            answer += " To moja codzienna praca w naszej osadzie."
            return answer
        "story":
            var story := str(profile.get("backstory", "Lubię poznawać nowych przyjaciół i pomagać mieszkańcom."))
            if friendship >= 20:
                story += " Dobrze, że możemy już na siebie liczyć."
            return story
        _:
            return "Miło mi z tobą porozmawiać. Może zapytasz mnie o coś jeszcze?"
