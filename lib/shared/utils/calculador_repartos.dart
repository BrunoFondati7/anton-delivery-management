class InformacionReparto {
  final String diaEntrega;
  final String franjaHoraria;

  InformacionReparto({required this.diaEntrega, required this.franjaHoraria});
}

class CalculadorRepartos {

  static InformacionReparto obtenerProximoReparto() {
    // Tomamos la fecha y hora actual del dispositivo del usuario
    DateTime ahora = DateTime.now();
    int diaSemana = ahora.weekday; // Lunes = 1, Martes = 2, ..., Sábado = 6, Domingo = 7
    int hora = ahora.hour;
    int minuto = ahora.minute;

    // Convertimos la hora actual a minutos totales del día para que la comparación sea exacta
    int minutosTotales = (hora * 60) + minuto;

    // Definimos los límites horarios en minutos
    int limiteManana = (10 * 60);       // 10:00 hs
    int limiteTarde = (17 * 60);        // 17:00 hs
    int limiteSabado = (15 * 60);       // 15:00 hs

    // --- LÓGICA PARA DÍAS DE LUNES A VIERNES ---
    if (diaSemana >= 1 && diaSemana <= 5) {
      // Si pide antes de las 10:00 AM, sale hoy mismo a la mañana
      if (minutosTotales < limiteManana) {
        return InformacionReparto(
          diaEntrega: "Hoy mismo",
          franjaHoraria: "10:00 a 12:30 hs",
        );
      }
      // Si pide entre las 10:00 AM y las 17:00 PM, sale hoy a la tarde
      else if (minutosTotales < limiteTarde) {
        return InformacionReparto(
          diaEntrega: "Hoy mismo",
          franjaHoraria: "17:00 a 19:00 hs",
        );
      }
      // Si ya pasó las 17:00 PM de un viernes, pasa al Sábado por la tarde
      else if (diaSemana == 5) {
        return InformacionReparto(
          diaEntrega: "Mañana Sábado",
          franjaHoraria: "15:00 a 17:00 hs",
        );
      }
      // Si pasó las 17:00 PM de Lun a Jue, pasa a la mañana del día siguiente
      else {
        return InformacionReparto(
          diaEntrega: "Mañana",
          franjaHoraria: "10:00 a 12:30 hs",
        );
      }
    }

    // --- LÓGICA PARA EL SÁBADO ---
    if (diaSemana == 6) {
      // Si pide el sábado antes de las 15:00 PM, sale ese mismo sábado
      if (minutosTotales < limiteSabado) {
        return InformacionReparto(
          diaEntrega: "Hoy Sábado",
          franjaHoraria: "15:00 a 17:00 hs",
        );
      }
      // Si ya es sábado después de las 15:00 PM, pasa directo al Lunes a la mañana
      else {
        return InformacionReparto(
          diaEntrega: "Próximo Lunes",
          franjaHoraria: "10:00 a 12:30 hs",
        );
      }
    }

    // --- LÓGICA PARA EL DOMINGO ---
    // Cualquier pedido del domingo pasa directo al lunes a la mañana
    return InformacionReparto(
      diaEntrega: "Próximo Lunes",
      franjaHoraria: "10:00 a 12:30 hs",
    );
  }
}