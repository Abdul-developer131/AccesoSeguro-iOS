package pe.com.novaandina.accesoseguro.portal;

import java.time.LocalDate;

import org.springframework.http.MediaType;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.web.WebAttributes;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;
import org.springframework.web.servlet.support.RequestContextUtils;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.PaseExternoForm;
import pe.com.novaandina.accesoseguro.dto.PaseFila;
import pe.com.novaandina.accesoseguro.exception.ConflictoException;
import pe.com.novaandina.accesoseguro.exception.SolicitudInvalidaException;
import pe.com.novaandina.accesoseguro.service.PortalPaseService;

/** Páginas del portal del administrador (Thymeleaf, sección 7.3). */
@Controller
@RequestMapping("/admin")
public class PortalController {

    private final PortalPaseService pases;

    public PortalController(PortalPaseService pases) {
        this.pases = pases;
    }

    /** Nombre del administrador para el encabezado de todas las páginas (nulo en el login). */
    @ModelAttribute("admin")
    AdminSesion admin(@AuthenticationPrincipal AdminSesion admin) {
        return admin;
    }

    @GetMapping("/login")
    String login(HttpServletRequest request, Model model) {
        // Spring Security deja en la sesión el motivo del último intento fallido.
        HttpSession sesion = request.getSession(false);
        if (sesion != null && sesion.getAttribute(WebAttributes.AUTHENTICATION_EXCEPTION) instanceof AuthenticationException e) {
            model.addAttribute("error", e.getMessage());
            sesion.removeAttribute(WebAttributes.AUTHENTICATION_EXCEPTION);
        }
        return "admin/login";
    }

    @GetMapping({ "", "/" })
    String inicio() {
        return "redirect:/admin/pases";
    }

    @GetMapping("/pases")
    String pases(Model model) {
        var todos = pases.listar();
        model.addAttribute("pendientes", todos.stream().filter(PaseFila::pendiente).toList());
        model.addAttribute("revisados", todos.stream().filter(p -> !p.pendiente()).toList());
        return "admin/pases";
    }

    @PostMapping("/pases/{id}/aprobar")
    String aprobar(@AuthenticationPrincipal AdminSesion admin, @PathVariable Integer id, RedirectAttributes flash) {
        PaseFila pase = pases.aprobar(admin.id(), id);
        flash.addFlashAttribute("mensaje", "Aprobado el pase de " + pase.visitante() + " para el "
                + pase.fechaVisita() + ". El invitante ya puede compartir el QR desde la app.");
        return "redirect:/admin/pases";
    }

    @PostMapping("/pases/{id}/rechazar")
    String rechazar(@AuthenticationPrincipal AdminSesion admin, @PathVariable Integer id,
            @RequestParam(required = false) String motivo, RedirectAttributes flash) {
        PaseFila pase = pases.rechazar(admin.id(), id, motivo);
        flash.addFlashAttribute("mensaje", "Rechazado el pase de " + pase.visitante() + ".");
        return "redirect:/admin/pases";
    }

    @GetMapping("/pases/nuevo")
    String nuevo(Model model) {
        model.addAttribute("form", new PaseExternoForm(LocalDate.now(TiempoConfig.ZONA_LIMA)));
        return "admin/nuevo";
    }

    @PostMapping("/pases/nuevo")
    String crear(@AuthenticationPrincipal AdminSesion admin, @Valid @ModelAttribute("form") PaseExternoForm form,
            BindingResult errores, Model model, RedirectAttributes flash) {
        if (errores.hasErrors()) {
            return "admin/nuevo";
        }
        try {
            Integer id = pases.crearExterno(admin.id(), form);
            flash.addFlashAttribute("mensaje", "Pase creado. Descarga el QR y envíalo a la empresa.");
            return "redirect:/admin/pases/" + id;
        } catch (SolicitudInvalidaException e) {
            // Documento con formato inválido o fecha fuera de rango: se vuelve al formulario con los datos.
            model.addAttribute("error", e.getMessage());
            return "admin/nuevo";
        }
    }

    @GetMapping("/pases/{id}")
    String detalle(@PathVariable Integer id, Model model) {
        model.addAttribute("pase", pases.fila(id));
        model.addAttribute("usado", pases.qrUsado(id));
        return "admin/detalle";
    }

    @GetMapping(value = "/pases/{id}/qr.png", produces = MediaType.IMAGE_PNG_VALUE)
    @ResponseBody
    byte[] qr(@PathVariable Integer id) {
        return pases.qrPng(id);
    }

    /** Pase inexistente, ya revisado, fecha pasada o motivo vacío: vuelve a la lista con el mensaje. */
    @ExceptionHandler({ ConflictoException.class, SolicitudInvalidaException.class })
    String errorDePase(RuntimeException ex, HttpServletRequest request) {
        RequestContextUtils.getOutputFlashMap(request).put("error", ex.getMessage());
        return "redirect:/admin/pases";
    }
}
