#include <httplib.h>

#include <iostream>
#include <string>
#include <string_view>

namespace {
constexpr auto health = R"({"project":"SWUCPC","status":"ok","revision":")"
                        SWUCPC_REVISION R"("})";

int check_health() {
    httplib::Client client("127.0.0.1", 8080);
    client.set_connection_timeout(1, 0);
    client.set_read_timeout(1, 0);
    auto reply = client.Get("/healthz");
    return reply && reply->status == 200 && reply->body == health ? 0 : 1;
}
} // namespace

int main(int argc, char** argv) {
    if (argc == 2 && std::string_view(argv[1]) == "--healthcheck") {
        return check_health();
    }

    httplib::Server server;
    server.new_task_queue = [] { return new httplib::ThreadPool(2); };
    server.Get("/healthz", [](const httplib::Request&, httplib::Response& res) {
        res.set_header("Cache-Control", "no-store");
        res.set_content(health, "application/json");
    });
    server.Get("/", [](const httplib::Request&, httplib::Response& res) {
        res.set_header("Cache-Control", "no-store");
        res.set_file_content("index.html", "text/html; charset=utf-8");
    });

    // Only the container needs to accept traffic from outside its namespace.
    const bool container = argc == 2 && std::string_view(argv[1]) == "--container";
    const auto host = container ? "0.0.0.0" : "127.0.0.1";
    std::cout << "SWUCPC " SWUCPC_REVISION " listening on " << host << ":8080" << std::endl;
    return server.listen(host, 8080) ? 0 : 1;
}
