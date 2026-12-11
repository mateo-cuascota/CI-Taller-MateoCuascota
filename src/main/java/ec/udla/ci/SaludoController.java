package ec.udla.ci;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class SaludoController {

    private final SaludoService servicio;

    public SaludoController(SaludoService servicio) {
        this.servicio = servicio;
    }

    @GetMapping("/api/saludo")
    public String saludo(@RequestParam(required = false) String nombre) {
        return servicio.saludar(nombre);
    }
}
