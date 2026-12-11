package ec.udla.ci;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

// Prueba de integración: levanta Spring y consulta el endpoint. Se ejecuta en la fase verify.
@SpringBootTest
@AutoConfigureMockMvc
class SaludoControllerIT {

    @Autowired
    MockMvc mockMvc;

    @Test
    void el_endpoint_responde_con_el_saludo() throws Exception {
        mockMvc.perform(get("/api/saludo").param("nombre", "Luis"))
                .andExpect(status().isOk())
                .andExpect(content().string("Hola, Luis"));
    }
}
