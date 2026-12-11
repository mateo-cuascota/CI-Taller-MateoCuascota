package ec.udla.ci;

import org.springframework.stereotype.Service;

@Service
public class SaludoService {

    public String saludar(String nombre) {
        if (nombre == null || nombre.isBlank()) {
            return "Hola, estudiante";
        }
        return "Hola, " + nombre.trim();
    }
}
