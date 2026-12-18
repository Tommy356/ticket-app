// Demo-Zugänge auf der Anmeldeseite: Klick füllt Benutzername und Kennwort aus.
(function () {
    var knoepfe = document.querySelectorAll('.demo-fuellen');
    var name = document.getElementById('benutzername');
    var pw = document.getElementById('kennwort');
    if (!name || !pw) { return; }
    knoepfe.forEach(function (k) {
        k.addEventListener('click', function () {
            name.value = k.getAttribute('data-benutzer');
            pw.value = k.getAttribute('data-passwort');
            document.querySelector('#anmeldeformular button[type=submit]').focus();
        });
    });
})();
