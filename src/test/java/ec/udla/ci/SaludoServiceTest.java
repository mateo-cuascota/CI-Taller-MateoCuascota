package ec.udla.ci;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

// Prueba unitaria: rápida, sin Spring ni red. Se ejecuta en la fase test.
class SaludoServiceTest {

    private final SaludoService servicio = new SaludoService();

    @Test
    void saluda_con_el_nombre_recortado() {
        assertEquals("Hola, Ana", servicio.saludar("  Ana "));
    }

    @Test
    void saluda_a_un_estudiante_si_no_hay_nombre() {
        assertEquals("Hola, estudiante", servicio.saludar(""));
    }
}
