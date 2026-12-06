// Publishes "hello from c++ N" on /lab_chatter_cpp at 2 Hz.
#include <chrono>
#include <memory>
#include <string>
#include "rclcpp/rclcpp.hpp"
#include "std_msgs/msg/string.hpp"
using namespace std::chrono_literals;

class Talker : public rclcpp::Node {
public:
  Talker() : Node("lab_cpp_talker") {
    pub_ = create_publisher<std_msgs::msg::String>("lab_chatter_cpp", 10);
    timer_ = create_wall_timer(500ms, [this]() {
      std_msgs::msg::String msg;
      msg.data = "hello from c++ " + std::to_string(count_++);
      pub_->publish(msg);
      RCLCPP_INFO(get_logger(), "published: %s", msg.data.c_str());
    });
  }
private:
  rclcpp::Publisher<std_msgs::msg::String>::SharedPtr pub_;
  rclcpp::TimerBase::SharedPtr timer_;
  size_t count_{0};
};

int main(int argc, char ** argv) {
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<Talker>());
  rclcpp::shutdown();
  return 0;
}
